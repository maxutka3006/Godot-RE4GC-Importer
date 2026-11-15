# Rooms

A room is a `.das` plus a set of `.dat` blocks streamed beside it. The importer can build one block,
all of them, or exactly the set the game would hold in memory at a given spot.

## What a room archive holds

| Tag | Contents | Used for |
| --- | --- | --- |
| `SMD` | the room's own bins, and the common bins when `flags & 0x10` | geometry |
| `TPL` | the palette, addressed by index | materials |
| `SMX` | per-work material parameters | cull, albedo, UV scroll |
| `LIT` | light records and the light environment | lights, fog, depth of field |
| `SAT` | collision triangle soup | collision, ground |
| `BLK` | block table, area table, connect table | streaming |
| `ETM` + `ETS` | etc model templates and their placement list | doors, windows, ladders |
| `SCD` | the room's script | only consulted for the alternate room state |

## Streaming: which blocks are in memory

The game keeps a small set of blocks resident and swaps the rest. Two functions decide:

- **`checkBlockArea(pos)`** picks a trigger volume. It shifts the point **up by 200** (thousandths
  of a metre — 0.2 m of tolerance, not 200 m) and tests it against every area's height band and the
  inner side of its four edges (`areaHitCheck_xz4`).
- **`checkBlockConnect()`** then keeps the area's own block plus the blocks its link record names.

For r100 that gives:

| Area | Blocks | Placements | Meshes | Triangles |
| --- | --- | --- | --- | --- |
| 0 | `[0, 1, 2]` | 188 | 122 | 84 687 |
| 1 | `[1, 2, 3]` | 228 | 137 | 112 150 |
| 2 | `[2, 3, 4]` | 209 | 114 | 119 886 |
| 3 | `[3, 4]` | 155 | 86 | 101 471 |
| all five | — | 312 | 177 | 155 787 |

All four areas carry `pri = 0`, so priority decides nothing and the last matching area wins — the
same as the game's loop, which does not break on an equal `pri`.

`Re4Stage.blk_areas()` returns `{areas, blocks, map, boxes}`; `blk_area_at(boxes, pos)` returns
`{area, pri}`. The point is in **metres** at the call site and is scaled by 1000 before the test,
because the BLK stores thousandths:

```gdscript
var start_pt: Vector3 = (opts["block_area_pos"] as Vector3) * 1000.0
want_area = int(blk_area_at(blk_at.get("boxes", []), start_pt).get("area", -1))
```

Passing metres straight in was a real bug: it produced 15 bridge modules instead of 5, because the
mistaken test landed in area 2.

## Placement

Every work record is placed. The game skips only `WorkNo == 0xFF`; there is no visibility flag
(`src/game/scroll.cpp`, `setObj()`):

```c
for (i = 0; i < pSmd->nModel; i++, w++) {
    if (w->WorkNo == 0xFF) {
        continue;
    }
    obj = ObjMgr.createBack(cObjMgr::ID_SCROLL);
    /* … */
}
```

`smxInit()` is called for `WorkNo != 0xFE` and only assigns material parameters — it cannot hide
anything. Neither can `be_flag`: that belongs to enemies and boxes (`em3b.cpp:161`,
`embox.cpp:377`), not to works.

So: **an object that looks duplicated in an import is either duplicated in the data, or the importer
built blocks the game would not have resident.**

### Naming

Mesh nodes are named `w%03d`, where the number is the **record index**. `WorkNo` is a different
number: r100 block 0 starts at `index: 0, work_no: 13`. Lists written by index and masks written by
`WorkNo` do not line up, and it is worth checking which one a probe prints.

### The bridge case

r100 contains **eighteen** instances of one 2108-triangle bridge module (deck 1120 tris, towers and
cables 726), spread from `x = −122` to `x = +95` in five blocks plus one DAS work. Eighteen distinct
`(block, work_no)` keys — no repeats. Built with all blocks they chain into a continuous viaduct
across the room, which is what "extra bridges" looked like. In area 0 exactly five remain, and that
is what the game shows. Spec numbers are in [formats.md](formats.md).

## Materials

**Flat-black filler.** The debug build fills palette slots of art it omits with a constant that
decodes to a flat black texture — in r100 the four slots the forest uses, so the whole wood reads as
black spikes. `empty_grey` (on by default) reports the count in `stats.empty_tex` and draws a neutral
swatch instead.

**SMX.** `cull`, `color` and `ot_type` are applied per work; `tex_u`/`tex_v` become a UV scroll on
`SmxScroll.gd`, because Godot has no per-surface animation track that survives a shared mesh:

```gdscript
m.uv1_offset = Vector3(fposmod(m.uv1_offset.x + speed.x * delta, 1.0),
        fposmod(m.uv1_offset.y + speed.y * delta, 1.0), 0.0)
```

**Alpha.** Alpha test is `SCISSOR` only when the poly header's flag bit `4` is set, the alpha texture
comes from header field `14`, and the reference from field `20`. Do not pick `SCISSOR` by inspecting
the texture: the debug art has soft, mostly transparent textures that are drawn with blending, not
cut out.

**A flat alpha is a veil, not a cut-out.** When every texel of the alpha channel holds one value
below 1, there is nothing to cut away and nothing opaque to keep, so an alpha scissor passes every
pixel and the surface becomes a solid slab. Such a material is blended instead —
`TRANSPARENCY_ALPHA` with depth write off, so it tints what lies behind it. The six panes of the
r120 police car are a 16×8 tile at exactly 0.60; scissored, they were opaque boards and the whole
cabin was invisible behind them.

**Two coats on one pane.** That car puts a second, bright sheet on the same five panes: the grime
of `s32`–`s47`, 128×128 at 0.60 and luma 0.55, over the dark tint at luma 0.22–0.32. Composed they
reach 1 − 0.4² = 0.84 and the bright one wins the tone. On frame 575 of `r120s00` the left third of
the shot measured 99.5/106.1/111.9 against the console capture's 71.0/67.1/59.3. So a bright veil
on a model that also carries glass stays in the mesh and draws nothing: `is_bright_veil()` is the
test, and `attach_mesh()` gives that surface an invisible material — the surface stays put, because
part and surface indices address the same arrays.

## Dedupe

r100 stacks block pieces on themselves. `dedupe_overlap` drops a piece whose footprint covers more
than N % of an identical piece already placed:

```gdscript
{"dedupe_overlap": (float(int(opts.get("dedupe_overlap", -1))) / 100.0
        if int(opts.get("dedupe_overlap", -1)) >= 0 else 0.0)}
```

Off by default, and it should stay off when measuring: identity finds nothing in r100, overlap finds
real joints as well as real duplicates. A distance threshold is worse — at 3/6/8/12/18/24 m it leaves
36/28/22/16/12/10 of the 38 road modules, deleting genuine segments.

## Etc models

Doors, windows, ladders, racks and torches come from `ETM` (templates) and `ETS` (placement), created
by `EtcModelDataLoad` + `EtcModelListSet`. **`ETS_DATA` has no scale**, and every `Et*_init` passes
only position and angle (`src/etc/EtcModel.cpp:399`, `:450`, `:523`):

```c
em = SetBox(bin, tpl, &d->pos, &d->ang, 0, d->type);
```

The importer used to read a scale out of the struct's padding, which resolved to `0.0001` and shrank
the house to nothing. With the scale removed, `et0d_02` measures **1.30 × 2.30 × 0.06 m** — a window
of the right size, once the walls around it are there.

## Script models

r100's script places the truck, its trailer and two cops directly with `SetObjSmd`, and they are not
scroll records. `script_models` (on) builds them; `room_flag_10` and `eff_country` select the room's
alternate states (officers already dead, country build), both off by default — matching what the
script itself sets on `JumpPoint 1`.

## Ground and collision

- `collision` — the SAT as a mesh, no physics.
- `sat_collision` — the same triangles as a `StaticBody3D` with a concave shape, so the room can be
  walked.
- `sat_ground` — terrain **generated** from the SAT slope group, for rooms whose ground art is
  absent (r101 has no `.dat` beside its `.das`, so the collision is the only floor the room
  describes). `sat_ground_tex` picks the palette slot, `-1` inherits the room's widest flat work;
  `sat_ground_tile` sets metres per tile.

The seam between generated ground and the room's own floor geometry is still visible in some views.
