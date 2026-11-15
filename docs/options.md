# Options

Every option, its default, and why it exists. The dialog in the editor builds these rows from the
same list, so the names here are the names in `opts`.

## Room

| Key | Default | Values | Meaning |
| --- | --- | --- | --- |
| `build_meshes` (`meshes`) | `true` | bool | build geometry at all |
| `textures` | `true` | bool | decode the palette and assign materials |
| `empty_grey` | `true` | bool | the debug build's filler slots decode to flat black; draw a neutral swatch instead |
| `script_models` | `true` | bool | objects the room's script places with `SetObjSmd` (r100: truck, trailer, two cops) |
| `etc_models` | `true` | bool | doors, ladders, windows, racks, torches from ETM + ETS |
| `room_flag_10` | `false` | bool | `Room_flg` bit 10 set: the officers are already dead, the truck has left the bridge |
| `eff_country` | `false` | bool | the `eff_country` variant of the room |
| `lights` | `false` | bool | room lights from LIT |
| `light_shadows` | `false` | bool | Godot shadow maps from the same records — an addition, the game only shades |
| `fog` | `false` | bool | room fog from LIT |
| `collision` | `false` | bool | SAT as a mesh |
| `sat_ground` | `false` | bool | generate terrain from the SAT slope group |
| `sat_ground_tex` | `-1` | int | ground palette slot; `-1` inherits the room's widest flat work |
| `sat_ground_tile` | `4` | int | metres per ground tile |
| `sat_ground_slopes` | `true` | bool | include the terrain relief; without it the ground is one flat plate |
| `sat_collision` | `false` | bool | the same triangles as a `StaticBody3D` |
| `dedupe_overlap` | `-1` | int % | drop pieces covering more than N % of an identical piece already placed; `-1` off |
| `block` | `-1` | int | one `.dat` block, `-1` all |
| `block_area` | `-1` | int | blocks of one trigger area, `-1` all |
| `block_area_pos` | — | `Vector3` | resolve the area from a world point (metres) instead of a number |
| `room_works` | `false` | bool | the two SMD tables inside the `.das`; resource descriptions, not scene instances |
| `bridge_variant` | `-1` | int | `-1` both bridge sets, `0` works 37/38, `1` works 23/44 |

Why the defaults look the way they do:

- **`room_works` off.** The two SMD tables in r100's own `.das` describe resources. Drawing them as
  scene instances adds room copies the game does not show.
- **`dedupe_overlap` off.** Identity comparison finds nothing in r100; overlap finds real joints too.
  A knob is honest, a silent rule is not.
- **`block_area_pos` over `block_area`.** The number is a guess; the point is a fact. The area comes
  out of the BLK volumes exactly as `checkBlockArea` would pick it.
- **`light_shadows` off.** The console shades, it does not cast maps. Turning it on is a choice about
  the look, so it is never made for you.

## Event

| Key | Default | Meaning |
| --- | --- | --- |
| `camera` | `true` | camera and cuts |
| `split_cuts` | `false` | one animation per cut, no interpolation across seams |
| `hold_cuts` | `true` | repeat the previous cut's last sample 2 ms before each seam, so no span glides between shots |
| `characters` | `true` | bodies, motions, placement |
| `morphs` | `true` | face morphs on the CPU |
| `hair` | `true` | hair strands |
| `hair_gravity` | `1.0` | `1.0` is the game's own pull; lower values hold the fringe higher |
| `coat` | `true` | jacket tails |
| `holster` | `false` | holster strap; `testHolsterSetLeon` returns unless `pl_costume == 1` |
| `weapon` | `true` | weapon in hand |
| `room` | `true` | room from the event's name, at the origin |
| `lights` | `true` | room LIT |
| `light_shadows` | `false` | shadow maps from LIT |
| `filters` | `false` | depth of field from the cut's light environment |
| `lit_fallback` | `true` | use the room LIT when the event's `.lit` is missing |
| `sound` | `true` | the event's wav as a track of `cuts`, keyed at `0.0` |
| `fade_in` | `false` | full-screen black that clears over `fade_time`; the `.evd` carries no fade, the room script drives it |
| `fade_in_start` | `0.0` | seconds of black held before the ramp |
| `fade_time` | `1.0` | ramp length in seconds, used by both fade directions |
| `fade_out` | `false` | clear to black over the last `fade_time` of the event |
| `fov_gc` | `false` | `fov × 0.752`, the console's 16:9 band of a 4:3 frame |
| `texrender` | `false` | the car window's mirror pass (`TexRenderMirror.gdshader`), WIP — see `roadmap.md` §3 |
| `texrender_model` | `obm3010f` | model whose surfaces take the shader |
| `texrender_blend` | `0.4` | `MirrorDraw2`'s `invisibleFactor` for this glass |
| `texrender_cuts` | — | cuts whose `mirror` is on; r120: `0,2,6` |
| `fps` | `29.97` | timeline rate — a wrong value stretches every cut |
| `unit` | `0.001` | millimetres → metres |

`fps` and `unit` are the two numbers that can ruin an import without any visible error: the camera
still moves, it just moves at the wrong speed or stands in the wrong place.

## Model

| Key | Default | Meaning |
| --- | --- | --- |
| `textures` | `true` | decode the palette |
| `animations` | `true` | MOT entries in the archive, or loose `.mot` files beside the `.drs` |
| `all_models` | `false` | every BIN of the archive in one scene, without motions |
| `bin` | — | the picked BIN, `{index, data}` |

A model archive carries the motions of its whole family (`em10.drs` keeps 267 that fit the body), so
a scene of every model would repeat that library on each one. Hence `all_models` builds them bare.

## Return values

`load_stage(path, opts)` → `{ok, error, room, blocks, smx, lit, sat, etc, …}`

`build(stage, opts)` → `{ok, error, root, stats}`

`build_event_scene(path, opts)` → `{ok, root, info{cuts, characters, start_anim}}`

`build_characters(path, opts)` → `{ok, root, built, skipped, placed, models}`

`MeshBuilder.parse(data)` → `{ok, error, parts, version, …}`

`TplTexture.parse(data)` → `{ok, error, textures[…]}`; `to_image(tex)` → `Image`.
