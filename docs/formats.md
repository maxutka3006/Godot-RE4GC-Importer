# Formats

Every layout here comes from the decompilation of the GameCube debug build (`G4BE08`) and is
implemented in `re4/`. Offsets are hexadecimal. All multi-byte values are **big-endian**.

## The container: `.das`, `.drs`, `.evd`

One container format serves rooms, models and events. `RE4BinaryParser.open_container()`:

| Field | Value |
| --- | --- |
| Record table | `0x400` bytes at the start of the file; the body begins right after it |
| Alignment | everything is `0x20`-aligned |
| Fill byte | `0xCD` — the packer's uninitialised-buffer fill; a body of `0xCD` is not data |
| `0xFFFFFFFF` | terminates the record table |
| `0xFFFFFFFE` | "no sound bank" |

Each record is a tag (`SMD`, `TPL`, `SMX`, `LIT`, `SAT`, `BLK`, `ETM`, `ETS`, `SCD`, `BIN`, `MOT`,
`EVD`, `FNT`, …), an index, and a body. A container body can itself be a container: an `.evd` holds
event blocks, a `.drs` holds BIN + TPL + MOT, a room's `.dat` holds one SMD and one palette.

yz2-compressed payloads (the main model plus a run-length side model) are decoded by
`RE4BinaryParser.yz2_decode()`:

```gdscript
const YZ2_N_MAIN := 0x500   # 0x400 literals + 0x100 dictionary runs
const YZ2_N_SIDE := 0x100   # the run-length model
const YZ2_CUM_TOTAL := 0x8000
const YZ2_RING := 0x200     # 512-entry dictionary ring per context
```

## `cSmdWork` — one placement record

Stride `0x48` inside an SMD's work table.

| Offset | Field | Notes |
| --- | --- | --- |
| `0x00` | `Pos` | 3 × `s32`, thousandths of a metre |
| `0x0C` | `Ang` | 3 × `s16`, 65536 = full turn |
| `0x18` | `Scale` | 3 × `f32` |
| `0x24` | `Bin` | `u8` — index into the SMD's bin table |
| `0x25` | `Tpl` | `u8` — palette index |
| `0x26` | `Mot` | `u8` — motion index, `0xFF` = none |
| `0x27` | `WorkNo` | `u8` — the room's own id for this object; `0xFF` = unused, `0xFE` = not registered |
| `0x28` | `Radius` | `f32` |
| `0x2C` | `Flag` | `u32` |
| `0x44` | GC flags | `u32` — `Attribute`; `flags & 0x10` means the bin lives in the common SMD |

`SmdSetParam` in the game and `Re4Stage.build()` here consume the same fields in the same order.

## SMD header

`ModelData` (a "BIN") and the room's SMD share the header:

| Offset | Field |
| --- | --- |
| `0x00` | `pHead` |
| `0x08` | `x8` |
| `0x0C` | `pClr`, `0x10` `pTex`, `0x14` `pWeight` |
| `0x18` | `wPalNum u8`, `nParts u8`, `nDl u16` |
| `0x1C` | `pParts`, `0x20` `flags`, `0x24` `nTex` |
| `0x28` | `shift u8`, `0`, `wExtNum u16`; `0x2C` `shapeOfs` |
| `0x30` | `pVtx`, `0x34` `pNrm`, `0x38` `nVtx u16 | nNrm u16`, `0x3C` `version` |
| `0x40` | `blendOfs`, `0x44` `flipOfs` — version `0x20030818` only |

Two versions exist: `0x20010801` (old) and `0x20030818` (new). The `0x20030818` header carries the
blend (morph) table.

## Display lists

`MeshBuilder` decodes the display list stream into index triples:

```gdscript
const OP_QUADS := 0x80
const OP_TRIANGLES := 0x90
const OP_STRIP := 0x98
```

Vertex attributes: position `s16 × 3` plus a weight-palette index, normal `s8 × 3` or `s16 × 3`,
colour as an index into the `u32` RGBA array, texture coordinates `s16` scaled by `1/256`. Two
format flags change the reading:

```gdscript
const FLAG_TEX_S16_CLR := 0x80000000  # s16 texcoords and a colour array (all disc models)
const FLAG_NRM_S8 := 0x20000000       # compressed normals, 1/64
```

Corner indices are 16-bit fields and a vertex key must keep them that wide. `MeshBuilder` keys a
corner by its `(pos, nrm, clr, tex)` quadruple; packing `clr` and `tex` into 12 bits each wrapped the
index at 4096 and spilled its high bits into the colour field. `obm1a00` addresses texcoord 7103,
and the car interior came out smeared across its atlas until the key became a `Vector4i`: no field
has a width.

## BLK — streaming table

`BLK` holds the block table, the area table, and a connect table:

| Offset | Field |
| --- | --- |
| `0x0A` | `n_conn` (u16) |
| `0x0C` | `ofs_link` (u32) — per-block link records |
| `0x14` | `ofs_conn` (u32) |

An **area record** is `0x38` bytes:

| Offset | Field |
| --- | --- |
| `0x04` | `be_flag` |
| `0x05` | `type` |
| `0x08` | `floor` (f32, thousandths) |
| `0x0C` | `height` (f32) |
| `0x14` | four `(x, z)` corner points, `f32` each |
| `0x34` | `flags` |
| `0x36` | `areaNo` (u8) |
| `0x37` | `pri` (u8) |

Areas are quad prisms: a height band plus the inner side of all four edges. The point test is a
direct port of `areaHitCheck_xz4` from `src/game/area.cpp`, including the `+200` that makes the
band a little taller than it says (`Re4Stage.blk_area_at()`).

## SMX — per-work material parameters

Header `0x10`, records stride `0x90`, keyed by `WorkNo`. A record carries `model_no`, `id`,
`ot_type`, `cull`, `lit_mask`, `flag`, `color`, `spec`, `tex_u`, `tex_v`.

Only what a material needs is applied: `CullMode 0` → back-face culling, `2` → none;
`MaterialColor` → albedo; `TexU/TexV` → a UV scroll (see `SmxScroll.gd`). In the game,
`smxInit()` is called only for works whose `WorkNo != 0xFE`, and a missing record leaves the model's
own defaults — which is why several works in r100 render with no SMX influence at all.

## `.evd` — event

An event is a list of packets. Two of them create a cut:

- **packet 6, `ExePacket_Cam`** — names a camera motion bin; the cut lasts that motion's frame
  count (`CalMaxFrame`: `u16 maxFrame + 1`).
- **packet 8, `ExePacket_CamDammy`** — a cut with no camera; its length is `val.no`.

`CameraMotion::move()` evaluates four joints:

| Joint | Meaning |
| --- | --- |
| 0 | position |
| 1 | look-at point |
| 2 | roll |
| 3 | fov (radians in the file, degrees on output) |

Each joint is a `Vec` whose scalars live in `.y`. The event's timeline is the cuts in packet order.
In r100s03 that is 21 cuts, 1465 keys per camera track, 48.88 s.

## TPL — GameCube textures

Header: version (`0x0020AF30`), count, then a table of `(texture header offset, CLUT offset)` pairs.
A texture header holds height, width, GX format, data offset, wrap modes, filter modes and the LOD
range. Texels are tiled in 32-byte tiles (64 for RGBA8): 8×8 for 4 bpp, 8×4 for 8 bpp, 4×4 for
16 bpp; tiles row-major, texels row-major inside a tile.

Formats decoded: `I4`, `I8`, `IA4`, `IA8`, `RGB565`, `RGB5A3`, `RGBA8`, `C4`, `C8`, `C14X2`, `CMPR`.
Everything becomes RGBA8. A CLUT texel past the end of the palette comes out transparent instead of
stopping the parse.

## CAPDSP — AX ADPCM streams

`SND_SHD` header, big-endian, `0x7C` bytes padded to `0x80`:

| Offset | Field |
| --- | --- |
| `0x00` | `flag` — `0x1` stereo, `0x4` no loop |
| `0x04` | `samples` per channel |
| `0x08` | `nibbles` — data length, both channels |
| `0x0C` | `rate` (32000 in the retail streams) |
| `0x10` | `start_nbl`, `0x14` `lptop_nbl`, `0x18` `lpend_nbl` |
| `0x1C` | `offset` — ARAM address, unused here |
| `0x20` | `coef[16]` — left: `a1[8]` then `a2[8]` |
| `0x40` | `coefR[16]` — right, same order |
| `0x60` | `gain[2]`, `ps[2]`, `yn1[2]`, `yn2[2]`, `lps[2]`, `lyn1[2]`, `lyn2[2]` |

Data starts at `0x80` in `0x8000`-byte chunks: the first `0x4000` is the left channel, the second
the right one (`snd_str2.cpp` posts the two DMAs from `src` and `src + 0x4000`); a mono stream uses
the whole chunk. Frames are 8 bytes — one header byte (predictor `0..7` high nibble, scale `0..12`
low nibble) and 7 data bytes = 14 nibbles, high first. **The predictor state is never reset**, not
even between chunks: the console feeds one voice.

## ETS / ETM — the etc models

`ETS_DATA` is the placement list for doors, windows, ladders, racks and torches:

```c
struct ETS_DATA {
    u16 id;      /* 0x00 */
    u16 no;      /* 0x02 */
    u8  pad[0x10 - 0x4];  /* 0x04..0x0F  alignment, NOT a scale */
    Vec ang;     /* 0x10 */
    Vec pos;     /* 0x1C */
};
```

There is no scale field, and no `Et*_init` in `src/etc/EtcModel.cpp` reads one — they pass only
`&d->pos` and `&d->ang` into `SetBox`, `SetDoor`, `SetRack`, `SetLadder`, `SetTorch`. Reading a
scale out of the padding multiplies every window by `0.0001`; that bug is described in
[rooms.md](rooms.md#etc-models).

## SAT — collision

A triangle soup of quads and triangles with a header giving the file count and per-file bounds. The
importer takes it as a mesh and, on request, as a `StaticBody3D` with a concave shape. The slope
group right after the floors is what makes r101's terrain relief possible.

## The message font (`.fnt`)

A `.fnt` is two 32-bit offsets and two blobs: a TPL at the first offset, a width table at the
second, and `nothing else` — there is no `OSFontHeader` in the file even though `mes.cpp` keeps a
`FONT_HDR` define for the debug ROM font. The cell size is not stored either: `loadFont()` passes
it, `0x20` for `common_p.fnt` and `0x1C` for `common_j.fnt` (`mes.cpp:436`).

The width table is two signed bytes per cell — left and right bearing — and the advance is
`right - left`. Its first entry is a placeholder on an empty cell (`32/0`), which is why
`getSize()` has a special case for code 0. Measured against the atlas of `common_p.fnt`, entry `i`
belongs to cell `i` in 172 of 172 cases with an average error of 0.06 px, so the table is neither
shifted nor one entry short.

The atlas has no apostrophe of its own: the only single-stroke marks in it are the pair in cell
28, and that cell is the opening double quote. The exporter reads the left slab of that pair as a
narrow source rect and emits it as `'` (0x27) and `’` (0x2019) with an advance of 8, so a `Label`
typing `that's` draws the font's own art instead of an empty box. Both ids stay below 0x80 and
cannot collide with a game id, and the atlas keeps its 191 cells.

A message byte is addressed as `byte - 0x80 = cell` (`getCharCode()`, `mes.cpp:67`). That is the
only id the game ever asks for, and it is what the exporter writes first. A plain `Label` types
characters, so every cell of a `*_p` atlas that shows a known character also gets that character
as a second id; the atlas holds 32 x 32 cells, with `A..Y` at 39..63, `Z` at 64, `a..z` at 65..90
and the digits at 3..12.

Accented characters cannot be aliased: `é` is `0xE9`, and `0xE9` is also the game id of cell 105
(`0x80 + 105`), so a second id there would point one of them at the wrong picture. Those cells keep
the game id alone.

The tail of the Latin atlas, from cell 160, is the money and symbol run: `°`, `¡`, `¿`, the
apostrophe, the trademark, `;`, `#`, `@`, the four arrows and the `PTAS` sign at 172. Cells 173..191
are empty in the art and carry no ink. Cell 28 is the opening double quote and 29 the closing one;
the apostrophe is a mark of its own in cell 163, 7 px wide, and the font writes it as both `'`
(0x27) and `’` (0x2019). An earlier pass cut it out of the left slab of cell 28 — that reuse is
gone, the atlas had the right glyph all along.

`°`, `¡` and `¿` get no plain-character alias: their codes, 0xB0, 0xA1 and 0xBF, are the game ids
of cells 176, 161 and 191, so an alias would take a cell away from the game's own text.

A real character is written as a second id of the same cell, but only when its code lies outside
`0x80..0x11F` — that window is the game's own numbering, so `é` (0xE9) stays game-only while `”`
(0x201D) and `™` (0x2122) are free. Measured on `common_p.fnt`: 286 ids for 191 drawn cells.
