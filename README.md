# Godot RE4 GC Importer

An importer for **Resident Evil 4 (GameCube)** assets into **Godot 4**. It reads the game's own
archives — rooms, events, models, textures, motion, sound — and turns them into ordinary Godot
scenes and resources that you can open in the 3D view, play in the Animation panel, or build on
from script.

Written against the **debug build of RE4 for the GameCube** (build of 25.11.2004, game ID
`G4BE08`), and grounded in the **decompilation of that build** published in
[adonis-singh/re4](https://github.com/adonis-singh/re4). Every layout this importer reads is a
port of a structure the game itself uses, not a guess from a hex editor.

> **Status: work in progress.** Rooms, cameras, characters and models import and render. Several
> subsystems are still approximations or unfinished — see [Status](#status) and
> [docs/roadmap.md](docs/roadmap.md) before you rely on any of it.

<img width="1440" height="860" alt="Godot 4.7.2 editor with a room and an event loaded from the author's own copy of the game. Resident Evil 4 (2005) assets (© Capcom Co., Ltd.) This screenshot is not covered by the CC0 dedication." src="https://github.com/user-attachments/assets/6121c9c0-a160-4e6a-8019-c3a926b5fa2e" />

---

## Table of contents

- [What it does](#what-it-does)
- [Requirements](#requirements)
- [Installation](#installation)
- [Quick start in the editor](#quick-start-in-the-editor)
- [Data exporters](#data-exporters)
- [Options](#options)
- [Scripting API](#scripting-api)
- [How it maps to the game](#how-it-maps-to-the-game)
- [Supported formats](#supported-formats)
- [Status](#status)
- [Known limitations](#known-limitations)
- [Testing](#testing)
- [Contributing](#contributing)
- [Documentation](#documentation)
- [Licensing and legal](#licensing-and-legal)
- [AI disclosure](#ai-disclosure)
- [Credits](#credits)

---

## What it does

Three scene importers and four data exporters, all reachable from **Project → Tools** once the
plugin is enabled:

| Menu entry | Input | Output |
| --- | --- | --- |
| `RE4: Import room (.das)…` | `St1/r100.das` | `res://imported/r100_room.tscn` — the room as `Node3D` → `Block00…Block04` → one `MeshInstance3D` per placement record |
| `RE4: Import event (.evd)…` | `Evd/r100s03.evd` | `res://imported/r100s03_cuts.tscn` — an `AnimationPlayer` with one animation per cut, the animated `Camera3D`, the characters with their motions, optional room attached |
| `RE4: Import model (.drs / .bin)…` | `em/pl00.drs` | `res://imported/pl00_model.tscn` — one BIN out of the archive, rigged and textured |
| `RE4: Import sound (.capdsp / .sbb)…` | `Snd/*.sbb` | `.wav` files under `res://audio/re4/<bank>/` |
| `RE4: Import sound banks (a folder with .hed)…` | `bgm/bio4str.hed` + `bio4bgm.sbb` | `.wav` per stream under `res://audio/re4/bgm/`; the .hed holds the headers and the bank the samples (see [docs/sound.md](docs/sound.md)) |
| `RE4: Import screen sounds (a folder with .snd)…` | the `ss/` tree | `.wav` per record of every `title.snd` under `res://audio/re4/ui/` (see [docs/sound.md](docs/sound.md)) |
| `RE4: Import GUI/HUD textures (.das / .dat)…` | `core.das`, `SS/…/title.dat` | PNG + TPL resources |
| `RE4: Import GUI textures (ss folder)…` | the whole `ss/` tree | PNG per interface texture, one subfolder per archive under `res://imported/ss_tex/` (see [docs/ss.md](docs/ss.md)) |
| `RE4: Import message font (.fnt)…` | `.fnt` | AngelCode BMFont + atlas; a `*_p` font also answers ASCII, so a plain `Label` can type (see [docs/formats.md](docs/formats.md)) |
| `RE4: Import TPL textures (.tpl)…` | `.tpl` | PNG per palette entry |
| `RE4: Import bitmap font (.tpl)…` | `.tpl` | a bitmap font cut into 8×16 cells |

The same code is callable from GDScript in a headless run — nothing depends on the editor
(see [Scripting API](#scripting-api)).

---

## Requirements

- **Godot 4.7.2** — the version everything in this repository was developed and tested against.
  `project.godot` declares `config/features=PackedStringArray("4.7")`; 4.8 should work but is not
  tested.
- **Original game files.** This repository contains **no game assets whatsoever**. You need your
  own copy of the game, extracted to a directory tree the importer can read. The importer was
  written for — and is only verified against — the **debug build** (`G4BE08`, 25.11.2004), because
  that is the build the decompilation targets and the one whose scripts still carry their debug
  paths. Retail discs differ in places and are not supported yet.
- A filesystem layout with at least:
  ```
  files/St1/r100.das
  files/St1/r101.das
  files/Evd/r100s03.evd
  files/em/pl00.drs
  files/em/em10.drs
  ```
  The importer opens files by **absolute path**; they do not have to live inside the project.

### A note on copyright

RE4 and everything inside its archives belong to **Capcom**. The decompilation this work is based
on belongs to its authors, with the reconstructed game code staying the property of Capcom,
Nintendo and CRI Middleware. **Do not commit game data to this repository, to a fork of it, or to
any release.** The importer reads files you already own; it ships nothing.

---

## Installation

1. Copy `re4/` and `addons/re4_importer/` into your Godot project.
2. **Project → Project Settings → Plugins** → enable **RE4 Importer**.
3. The tools appear under **Project → Tools**.

Nothing is auto-imported on project open; the plugin only registers the menu entries and builds
scenes on request.

---

## Quick start in the editor

### A room

1. **Project → Tools → `RE4: Import room (.das)…`**, pick `r100.das`.
2. In the dialog choose what goes into the scene. Defaults are sane: meshes, textures, neutral fill
   for missing textures, script models (the truck and the cops), etc models (doors, windows,
   ladders).
3. Press **Import**. The scene opens and prints a summary:

   ```
   RE4: room r100.das -> res://imported/r100_room.tscn (4321 ms, 297 records, 188 placed, 84687 triangles, 4 script models)
   ```

4. The hierarchy is `Room_r100` → `Block00` … `Block04` → one `MeshInstance3D` per placement. All
   in metres: a RE4 room is roughly 240–300 m across, and event cameras stand in the same space, so
   a room and its cutscene can share one scene.

A room is streamed from several `.dat` blocks that **overlap in space**. Which blocks the game
actually holds in memory depends on where the player stands (see
[docs/rooms.md](docs/rooms.md)); the importer can build one block, all of them, or exactly the set
for a trigger area.

### An event (cutscene)

1. **Project → Tools → `RE4: Import event (.evd)…`**, pick `r100s03.evd`.
2. Keep **Camera and cuts**, **Characters and motions**, **Room from the event name**, **Room
   lights** on.
3. Select the `AnimationPlayer` in the resulting scene. The Animation panel lists
   `cut01_cam_s03_000`, `cut02_cam_s03_001`, … and `cuts` — the whole 48.9-second scene with
   markers at the seams. Tick **Loop** on a single cut and drag the slider: the camera moves in the
   3D viewport, because the cuts animate the `Camera3D` of that same node.

### A model

1. **Project → Tools → `RE4: Import model (.drs / .bin)…`**, pick `em/pl00.drs`.
2. Pick the BIN from the list — each row shows the triangle count and whether a palette is present.
3. **Textures** and **Animations** on gives a rigged, skinned character with a motion.

---

## Data exporters

These write resources instead of a scene:

```gdscript
const EXP := preload("res://re4/Re4Export.gd")
const SND := preload("res://re4/Re4Sound.gd")

# every stream of a sound bank as its own wav
var s := SND.import_file("…/Snd/bio4evt.sbb", "res://audio/re4/bio4evt")

# the HUD palette of core.das, or the title screens of SS/<lang>/title.dat
var t := EXP.export_tpls("…/core.das", "res://imported/core_tex")

# an .fnt message font as BMFont + atlas PNG
var f := EXP.export_font("…/msg.fnt", "res://fonts/re4")
```

---

## Options

Every importer asks first, and nothing is forced into a scene that you did not ask for. The full
reference with the reasoning behind each default lives in [docs/options.md](docs/options.md); this
is the short version.

### Room

| Option | Default | Meaning |
| --- | --- | --- |
| `meshes` | on | build geometry |
| `textures` | on | decode TPL palettes and assign materials |
| `empty_grey` | on | palette slots that hold the debug build's filler decode to flat black; draw them as a neutral swatch instead |
| `script_models` | on | objects the room's script places directly (r100: the truck, its trailer, two cops) |
| `etc_models` | on | doors, ladders, windows, racks, boxes from ETM + ETS |
| `room_flag_10` | off | r100 with `Room_flg` bit 10 set — the officers are already dead and the truck has moved off the bridge |
| `eff_country` | off | the `eff_country` variant of the room |
| `lights` / `light_shadows` / `fog` | off | the room's LIT records; shadows are a Godot-side addition, the game only shades |
| `collision` | off | SAT collision mesh |
| `sat_ground` | off | terrain from the SAT slope group (r101 has no `.dat` beside the `.das`, so its ground art is absent and the collision is the only floor the room describes) |
| `sat_ground_tex` | `-1` | ground palette slot, `-1` = inherit the room's widest flat work |
| `sat_ground_tile` | `4` | metres per ground tile |
| `sat_collision` | off | the same triangles as a `StaticBody3D`, so the room is walkable |
| `dedupe_overlap` | `-1` (off) | drop pieces covering more than N % of the piece already standing there — r100 stacks block pieces on themselves |
| `block` | `-1` | one `.dat` block, or all |
| `block_area` | `-1` | blocks of one trigger area, as the game streams them |
| `room_works` | off | the two SMD tables inside the `.das`; these are resource descriptions, not scene instances |
| `bridge_variant` | `-1` | r100 keeps two mutually exclusive bridge sets (works 37/38 or 23/44) |

### Event

| Option | Default | Meaning |
| --- | --- | --- |
| `camera` | on | camera and cuts |
| `split_cuts` | off | one animation per cut; otherwise `cuts` interpolates across the seams and at 60 fps shows a frame the game never draws |
| `hold_cuts` | on | repeat the previous cut's last sample 2 ms before each seam: the pose holds up to the cut and the jump lands inside the seam, where the game switches shot outright |
| `characters` | on | bodies, motions, placement |
| `morphs` / `hair` / `coat` | on | face morphs, hair and jacket-tail simulation (CPU) |
| `holster` | off | `testHolsterSetLeon` returns unless `pl_costume == 1`, and the story cutscenes play Leon in the jacket |
| `weapon` | on | the weapon in hand |
| `room` | on | room taken from the event's name (`r100s03` → `r100`), at the origin |
| `lights` / `light_shadows` | on / off | room LIT |
| `filters` | off | depth of field from the cut's own light environment |
| `lit_fallback` | on | use the room LIT when the event's `.lit` is missing |
| `sound` | on | the event's wav as an audio track of `cuts`, keyed at 0.0 |
| `fade_in` | off | black overlay that clears over `fade_time`: the `.evd` has no fade, the room script drives it (`FadeSetW`), so the times are typed in — r120s00 wants `4` and `2`, r120s01 `0` and `5.005` |
| `fade_in_start` | 0 | seconds of black before the ramp starts |
| `fade_time` | 1 | ramp length in seconds, both ways |
| `fade_out` | off | black over the last `fade_time` of the event |
| `fov_gc` | off | console framing: `fov × 0.752`, the 16:9 band of the 4:3 frame, no black bars |
| `fps` | `29.97` | timeline rate |
| `unit` | `0.001` | millimetres → metres |

### Model

| Option | Default | Meaning |
| --- | --- | --- |
| `textures` | on | decode the palette |
| `animations` | on | MOT entries from the archive, or loose `.mot` files beside it |
| `all_models` | off | every BIN of the archive in one scene, without motions |

---

## Scripting API

Everything the editor does is a static call.

```gdscript
const SL := preload("res://re4/StageLoader.gd")
const RS := preload("res://re4/Re4Stage.gd")
const EI := preload("res://re4/EvdImporter.gd")
const MB := preload("res://re4/MeshBuilder.gd")
const TP := preload("res://re4/TplTexture.gd")
const P  := preload("res://re4/RE4BinaryParser.gd")

# a room, for the block set the game keeps in memory at a given point
var stage := SL.load_stage("…/r100.das", {"blocks": true})
var room  := RS.build(stage, {"block_area_pos": Vector3(-99.685, 1.2, -1.343)})
add_child(room["root"])
print(room["stats"]["placed"], " placed, ", room["stats"]["triangles"], " triangles")

# an event
var ev := EI.new()
ev.fps  = 29.97
ev.unit_scale = 0.001
var cut := ev.build_event_scene("…/r100s03.evd", {"characters": true, "lights": true})
add_child(cut["root"])

# a bare model out of an archive
var archive := P.open_container("…/pl00.drs")
var model   := MB.parse(archive["entries"][0]["data"])
var texs    := TP.palette_textures(archive["entries"][1]["data"])
var mesh    := MB.to_array_mesh(model, {"bones": true})
```

`build()` returns `{ok, error, root, stats}`; `load_stage()` returns `{ok, room, blocks, smx, lit,
sat, …}`. Failure is reported in `ok`/`error`, never by a crash.

---

## How it maps to the game

The importer is a straight port of the game's own loaders. Where the game has a function, the
importer has the same function with the same order of operations:

| Game (decompilation) | Here |
| --- | --- |
| `src/game/read.cpp`, `roomdata.cpp` — the `.das` container and its SMD/TPL entries | `re4/StageLoader.gd` |
| `src/game/scroll.cpp` — `cSmdWork` placement, `SmdSetParam`, `smxInit` | `re4/Re4Stage.gd` |
| `src/game/block.cpp` — `checkBlockArea`, `checkBlockConnect`, MRAM residency | `Re4Stage.blk_areas()` / `blk_area_at()` |
| `include/model.h` `ModelData`, display lists | `re4/MeshBuilder.gd` |
| `src/game/event.cpp`, `cam_motion.cpp` — packets 6 and 8, `CalMaxFrame`, four camera joints | `re4/EvdImporter.gd` |
| `include/snd_drv.h`, `snd_str0.cpp`…`snd_str3.cpp` — AX ADPCM streams | `re4/Re4Sound.gd` |
| `src/etc/EtcModel.cpp` — `SetBox`, `SetDoor`, `SetLadder`, `SetTorch` | `Re4Stage._etc_models()` |

Two details worth knowing before reading the code:

**Every work is placed.** There is no visibility flag to filter placements by — only `WorkNo` `0xFF`
is skipped (`src/game/scroll.cpp`, `setObj()`):

```c
for (i = 0; i < pSmd->nModel; i++, w++) {
    if (w->WorkNo == 0xFF) {
        continue;
    }
    obj = ObjMgr.createBack(cObjMgr::ID_SCROLL);
    /* … placement, model, motion … */
}
```

So an object that looks duplicated in an import is duplicated in the data, or the importer built
blocks the game would not have resident. Both cases came up during development; both are explained
in [docs/rooms.md](docs/rooms.md).

**etc models carry no scale.** `ETS_DATA` is `id, no, padding, ang, pos` — every `Et*_init` passes
only `&d->pos` and `&d->ang` (`src/etc/EtcModel.cpp:399`, `:450`, `:523`):

```c
em = SetBox(bin, tpl, &d->pos, &d->ang, 0, d->type);
```

Reading a scale out of the padding shrinks every door and window to a fraction of a millimetre. It
is a mistake the importer used to make; it is documented here so it does not come back.

---

## Supported formats

| Extension | Contents | Read by |
| --- | --- | --- |
| `.das` | room archive: SMD, TPL, SMX, LIT, SAT, BLK, ETM, ETS, SCD | `StageLoader` |
| `.dat` | one streamed block of a room (SMD + TPL) | `StageLoader.load_block` |
| `.evd` | event: packets, camera motions, characters | `EvdImporter` |
| `.drs` | model archive: BIN, TPL, MOT | `MeshBuilder`, `FcvMotion` |
| `.bin` | a bare `ModelData` | `MeshBuilder` |
| `.mot` / `.fcv` | motion | `FcvMotion` |
| `.tpl` | GameCube texture palette (all GX formats incl. CLUT) | `TplTexture` |
| `.capdsp` / `.sbb` / `.snd` | AX ADPCM streams | `Re4Sound` |
| `.fnt` | message font | `MesFont` |

Binary layouts, field by field and with offsets, are in [docs/formats.md](docs/formats.md).

---

## Status

Honest accounting, because a WIP badge means nothing without it.

### Works

- `.das` container, SMD/TPL/BLK/SMX/LIT/SAT/ETM/ETS parsing.
- Room geometry with materials, per-block palettes, flat-black filler substitution.
- Block streaming by trigger area, computed from a world point the same way the game does.
- Script models (the truck, the cops) and etc models (doors, ladders, windows, racks, torches).
- Event cameras: cuts, per-cut animations, quaternion + fov tracks, console framing.
- Characters: skeleton from Parts records, weight palette, motions, face morphs.
- Hair and jacket-tail simulation on the CPU; weapon in hand.
- Models: BIN display lists, skinned meshes, archive motions.
- Textures: every GX format, including CLUT, with the debug build's filler handled.
- Sound: stream extraction to wav, event sound on the timeline.
- Data exporters: HUD/title textures, message fonts, bitmap fonts.
- SAT collision and a walkable ground body.

### Needs polish

- **Alpha and baked shadows.** Soft shadow cards and `material_shadow` polys are approximated; they
  are drawn with a transparency pass instead of the GameCube's own blend order. Some scenes still
  show a dark veil over lit geometry.
- **Unlit surfaces.** `UNSHADED` polys follow the room's lighting model, but the ambient term is
  not the console's; a scene without lights comes out darker than the game.
- **Lighting import.** LIT records are read, but the ambient, the fog falloff and the light masks
  are simplified.
- **Depth of field** from the cut's light environment is a `CameraAttributesPractical`, not the
  game's filter chain.
- **Hair and jacket-tail physics** are parameter-matched by eye against the game; gravity is
  exposed as a knob because the default does not suit every shot.
- **Ground.** r101 has no block art for its terrain, so the ground comes from SAT; the transition
  between the SAT ground and the room's own floor geometry is visible in places.
- **Performance.** Rooms build in seconds, but a full event with characters and room can take a
  while; no caching between runs yet.

### Not implemented

- GUI/HUD **scenes** (only the textures are exported), inventory, menus, text rendering in-game.
- ESF/EFF effects, particle systems, the item and enemy AI.
- The alternate costumes. The jacket Leon wears in the story cutscenes is the default costume and is
  imported; its tails are simulated, and that simulation is what still needs work. The holster strap
  is present but off by default.
- The car window's mirror pass (`TexRenderMirror.gdshader`, option `texrender`): the shader and the
  per-cut switch are in place, but the models the game draws into the reflection copy are not
  resolved, so the glass samples only the screen it already covers, and no frame has been matched
  against the game.
- Retail (non-debug) builds; Wii and later ports.
- MRAM/ARAM residency as a live simulation — the importer builds a static set instead.
- Room scripts (SCD) are not executed; they are only used to pick the alternate room state.

[docs/roadmap.md](docs/roadmap.md) has the longer list, including the open questions.

---

## Known limitations

- **Headless mode has no textures.** With `--headless` the dummy renderer cannot decode images, so
  any check that depends on materials must run under `xvfb-run` with `--rendering-driver opengl3`.
- **The importer assumes the debug build's data.** Retail files parse but differ in places.
- **Two bridge sets in r100.** Works 37/38 and 23/44 are mutually exclusive in the script; the
  importer draws one, the other, or both, but cannot know which the scenario picked.
- **Palette filler.** Four slots in r100 hold a constant that decodes to flat black; they are drawn
  as neutral grey unless you turn `empty_grey` off.

---

## Testing

The repository carries its probe and render scripts under `tests/`. They are development tools,
not a test suite, but they are how every claim in these docs was checked.

```bash
# does every script still compile?
xvfb-run -a -s "-screen 0 1280x720x24" \
  godot --path . --headless --script res://tests/check_scripts.gd
# -> SCAN total=<n> bad=0

# a render, which needs a real GL context
xvfb-run -a -s "-screen 0 1280x720x24" \
  godot --path . --rendering-driver opengl3 --script res://tests/render_s03c.gd
```

`tests/check_scripts.gd` is the one to run before committing: it loads and reloads every `.gd`
under `res://` and fails on the first one that does not parse. More in
[docs/testing.md](docs/testing.md).

---

## Contributing

Contributions are welcome. This is a hobby project with a long tail of unfinished formats, and
another pair of eyes on a binary layout is worth more than any amount of guessing.

### What is most useful

1. **Format findings.** A field, an offset or a flag this importer gets wrong, together with the
   record and the file you found it in. Point at the game's own code when you can —
   `src/game/scroll.cpp:126` settles an argument faster than a screenshot.
2. **Renders compared with the game.** The probes under `tests/` produce frames; a frame from the
   real game at the same camera is the strongest bug report there is. Say which room, which block
   set and which camera.
3. **Fixes from [docs/roadmap.md](docs/roadmap.md).** That file lists what is open, in the order it
   makes sense to attack it, and each item says how a fix would be checked.

### Ground rules

- **No game data, ever.** No `.das`, `.drs`, `.evd`, `.bin`, `.tpl`, no extracted textures, audio
  or models — not in an issue, not in a pull request, not in a release. Describe the file instead
  (`St1/r100.das`, entry 11, block 2): everyone can open their own copy. Details in
  [docs/licensing.md](docs/licensing.md).
- **A change needs a probe.** Every fix here was found by printing numbers or by comparing two
  renders; a change without one is a guess, and killing guesses is what `tests/` exists for. Send
  the probe that shows the bug, and the same probe showing it gone.
- **Keep the parse check green.** Before opening a pull request:

  ```bash
  godot --path . --headless --script res://tests/check_scripts.gd
  # must print: SCAN total=<n> bad=0
  ```

- **Style.** Tabs, `static func` where there is no state, `class_name` on the reusable scripts,
  `@tool` only where the editor needs it. Comments say *why* a layout is what it is and name the
  game function it comes from; the existing files are the style guide.
- **One topic per pull request.** A format fix and a UI tweak in one diff cannot be reviewed or
  reverted separately.

### Reporting a bug

Please include: the file and entry you fed it, the options you used, what you expected, what came
out, and the console output of the probe. For anything visual, the render plus a screenshot of the
same spot in the game. For a parse failure, the exact `BAD <path> (<reason>)` line from the check.

### License of contributions

By submitting a pull request you agree that your contribution is released under **CC0 1.0
Universal**, like the rest of the project (see [LICENSE](LICENSE)). You keep your authorship; you
just do not restrict what others may do with the code.

### Please be decent

This is a technical space about a 2005 game's file formats. Disagree with the offsets, not with the
person — and assume the other side has a file open that you do not.

---

## Documentation

| Document | Contents |
| --- | --- |
| [docs/architecture.md](docs/architecture.md) | module map, data flow, what each script owns |
| [docs/formats.md](docs/formats.md) | binary layouts with offsets: DAS, BLK, SMD, SMX, EVD, BIN, TPL, SND |
| [docs/rooms.md](docs/rooms.md) | rooms, blocks, trigger areas, dedupe, SAT ground, bridge variants |
| [docs/ss.md](docs/ss.md) | the interface set: item icons, chapter cards, the case and the message boxes |
| [docs/sound.md](docs/sound.md) | sound: a stream, and the `.hed` index with the bank it points into |
| [docs/events.md](docs/events.md) | events, cuts, cameras, characters, hair, coat, sound |
| [docs/options.md](docs/options.md) | every option, its default and why |
| [docs/testing.md](docs/testing.md) | running probes and renders, comparing against the game |
| [docs/roadmap.md](docs/roadmap.md) | what is unfinished and in what order it should be fixed |
| [docs/licensing.md](docs/licensing.md) | licenses, scope, and what may and may not be published |

---

## Licensing and legal

- **This project's own code** — `re4/`, `addons/re4_importer/`, `tests/`, the documentation — is
  released under **CC0 1.0 Universal** (see [LICENSE](LICENSE)). Do what you like with it; no
  attribution required, though it is appreciated.
- **Godot** is MIT-licensed; this is an editor plugin for it and adds no engine code.
- **The decompilation** used as the reference, [adonis-singh/re4](https://github.com/adonis-singh/re4),
  is licensed CC0 1.0 **for the parts written for that project** — build scripts, tools,
  configuration, documentation. Its `src/` and `include/`, the reconstructed game, SDK and
  middleware code, are **not** covered by that dedication and remain the property of Capcom,
  Nintendo and CRI Middleware. Treat them as reference material for research and preservation.
- **The game's assets** — models, textures, audio, scripts — belong to **Capcom**. They are not in
  this repository and must not be redistributed with it.
- [Andiweli/CubeEvil4-Android](https://github.com/Andiweli/CubeEvil4-Android), a native Android port
  of the same prototype, was consulted for behavioural questions (how the console streams and
  frames things). Since version 1.0.0 its licence is split: `port/` — the port's own renderer,
  runtime, tools, patches and documentation — is **GPL-3.0-or-later** with an additional
  permission to combine it with the game code, while the upstream tools, `config/` and `docs/`
  outside `port/` stay **CC0 1.0**, and releases up to 0.99.18-rc stay CC0 as published. Nothing
  from `port/` is copied into this repository: it was read for behaviour, and behaviour is not
  licensed.

If you publish a fork: keep the game data out of it, keep this notice, and make clear that the
importer is an independent tool that reads files you own.

### Screenshots

Images in this README show geometry, textures and characters from Resident Evil 4 (© Capcom Co., Ltd.), loaded from a private copy of the game for illustration only. No game assets are distributed in this repository. **The screenshots are excluded from the CC0 1.0 dedication** that covers the source code and documentation here.

---

## AI disclosure

The code in this repository was written with the help of **DeepSeek V4.1 Flash**, working from the
decompilation of the RE4 GameCube debug build (`G4BE08`, 25.11.2004) published as
[adonis-singh/re4](https://github.com/adonis-singh/re4), with [Andiweli/CubeEvil4-Android](https://github.com/Andiweli/CubeEvil4-Android)
consulted for behaviour. Every layout was cross-checked against those sources and against renders
compared with the game itself; the probe scripts under `tests/` are the record of that work,
including the dead ends.

---

## Credits

- **Capcom** — Resident Evil 4.
- **adonis-singh/re4** — the byte-identical decompilation of the GameCube debug build, without
  which none of the binary layouts here would be known.
- **Andiweli/CubeEvil4-Android** — the Android port of the same prototype, a second opinion on
  runtime behaviour.
- **Godot Engine** — MIT.
