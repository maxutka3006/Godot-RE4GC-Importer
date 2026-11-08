# Architecture

Everything is plain GDScript under `re4/`, with a thin editor layer in `addons/re4_importer/`.
Nothing is `@tool` except the plugin and the two scripts it instantiates, so the importer also runs
from a headless script with no editor present.

## Map

| Script | Lines | Owns |
| --- | --- | --- |
| `re4/RE4BinaryParser.gd` | 726 | containers: `.das`, `.drs`, `.evd`; yz2 decompression; record tables |
| `re4/StageLoader.gd` | 607 | one room: BLK areas, SMD blocks, SMX, works, transforms |
| `re4/MeshBuilder.gd` | 932 | `ModelData` (BIN) → arrays / `ArrayMesh`, materials, morph targets |
| `re4/TplTexture.gd` | 530 | GX textures, all formats, CLUT palettes |
| `re4/Re4Stage.gd` | 1573 | a room as a `Node3D` tree: blocks, lights, fog, etc models, SAT ground |
| `re4/EvdImporter.gd` | 1236 | events: cuts, cameras, characters, sound |
| `re4/Re4Character.gd` | 425 | BIN + motion → skeleton, skin, animations |
| `re4/FcvMotion.gd` | — | motion curves (`.fcv` / MOT) |
| `re4/Re4Morph.gd`, `Re4Hair.gd`, `Re4Coat.gd`, `Re4Holster.gd` | — | cutscene simulation on the CPU |
| `re4/Re4Sound.gd` | 328 | AX ADPCM → wav, bank scanning |
| `re4/Re4Export.gd`, `MesFont.gd` | 194 / — | textures, fonts |
| `re4/Re4Light.gd`, `Re4Filter.gd`, `Re4Letterbox.gd` | — | room lights, depth of field, framing |
| `re4/ExternalBins.gd`, `CutChain.gd`, `SmxScroll.gd` | — | bins outside the archive, cut ordering, UV scroll |
| `addons/re4_importer/plugin.gd` | 988 | menu, option dialogs, saving `.tscn` |

## Data flow

```mermaid
flowchart LR
    DAS["r100.das"] -->|StageLoader.load_stage| ST["stage{blocks, smx, lit, sat, etc}"]
    DAT["r100_00..04.dat"] -->|load_block| ST
    ST -->|Re4Stage.build| ROOM["Node3D room<br/>Block00..Block04"]
    EVD["r100s03.evd"] -->|EvdImporter| EVENT["Node3D event<br/>AnimationPlayer"]
    EVENT -->|room from the name| ROOM
    BIN["pl00.drs / .bin"] -->|MeshBuilder| MESH["ArrayMesh"]
    TPL["TPL"] -->|TplTexture| TEX["ImageTexture"]
    MESH --> CHAR["Re4Character<br/>skeleton + motion"]
    TEX --> ROOM
    TEX --> CHAR
```

The three stages are independent: a room can be built without an event, a model without a room, and
an event without the room (the characters then stand in empty space, which the plugin warns about).

## Conventions that run through all of it

**Millimetres become metres once, at the edge.** Positions in the archives are integers in
thousandths. `StageLoader.record_transform()` applies `MM_PER_METER` and the per-record scale:

```gdscript
static func record_transform(w: Dictionary, unit: float = MM_PER_METER,
        apply_scale: bool = true) -> Transform3D:
```

Every other module works in metres. The event importer exposes the same number as `unit_scale`,
because an event and a room have to agree on it or the characters float.

**Rotation is s16 per axis, full turn = 65536.** `Ang` in a work record is three `s16`, not degrees
and not radians; the conversion lives in `record_transform`.

**Everything is big-endian.** The GameCube is a PowerPC. Every read helper in `RE4BinaryParser` —
`be16`, `be32`, `_bef32` — is there because `StreamPeerBuffer`'s little-endian default would silently
produce garbage. A probe that reports `n_model=25344` for a block of 99 works is usually a
little-endian read, not a bad offset.

**Failure is a dictionary, not a crash.** Every entry point returns `{ok, error, …}`. The plugin
shows `error` in a dialog; the tests print it.

## The room builder, in order

`Re4Stage.build()` is linear and mirrors the game's own load sequence:

1. **Common bins** — the room's own bins live in the SMD entry of the `.das` (flag `0x10`).
2. **Palette** — TPL entries decoded to `ImageTexture`; the debug build's flat-black filler is
   reported and optionally substituted (`empty_grey`).
3. **Block set** — `block`, `block_area` or `block_area_pos` select which `.dat` files to read. The
   area is resolved from the BLK trigger volumes, not typed in.
4. **Per block** — parse the `.dat` container, take its SMD, place every used work, apply SMX
   material parameters, decode its BIN.
5. **Dedupe** — `dedupe_overlap` drops pieces that cover most of an identical piece already placed.
6. **Room-level extras** — script models, etc models (ETM + ETS), LIT lights, fog, SMX UV scroll.
7. **Collision** — SAT as a mesh and optionally as a `StaticBody3D`, plus an optional ground
   generated from the SAT slope group.

Each step appends to `stats`, which is what the plugin prints and what the probes assert on:

```gdscript
{"records": 0, "placed": 0, "no_bin": 0, "meshes": 0, "tpls": 0,
 "triangles": 0, "room_texs": 0, "tex_max": -1, "untextured": 0,
 "n_poly": 0, "quads": 0, "plain_tris": 0, "strips": 0, "strip_verts": 0,
 "empty_tex": 0, "script_models": 0, "script_tris": 0, "errors": []}
```

## Node naming

Rooms: `Room_<name>` → `Block%02d` → one `MeshInstance3D` per placement. The mesh node's name is
`w%03d` where the number is the **record index**, not `WorkNo`. The two differ (`index: 0,
work_no: 13` in the first record of r100 block 0), and confusing them has cost time — see
[rooms.md](rooms.md#naming).

Events: the event's basename → `Camera3D`, the characters, and an `AnimationPlayer` named `cuts`.

## Why the editor layer is separate

`plugin.gd` does three things the library must not: it asks, it saves, and it opens. The option
dialog is built from a declarative list of rows so that the same code works on a 1080p desktop and
at 200 % interface scale on an Android editor — thirteen checkboxes in one column do not fit on a
phone in landscape, so they are composed into two columns and moved into a `ScrollContainer` only
when the form really is taller than the viewport allows.

The file dialog is Godot's own, not the platform's:

```gdscript
_dlg.use_native_dialog = false
```

Android's SAF picker returns a rewritten display name, one file at a time, and a path that need not
exist. The built-in dialog walks the filesystem and returns exactly the path it shows.
