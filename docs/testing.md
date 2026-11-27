# Testing

There is no unit-test suite. What exists is a large set of **probe** and **render** scripts under
`tests/`, written while working out each format and each bug. They are development tools: run them
by name, read the printed numbers.

## Two run modes, and why both are needed

```bash
# compile check — no renderer needed
godot --path . --headless --script res://tests/check_scripts.gd

# anything that looks at materials, textures or pixels
xvfb-run -a -s "-screen 0 1280x720x24" \
  godot --path . --rendering-driver opengl3 --script res://tests/render_s03c.gd
```

`--headless` uses the dummy renderer: **textures do not decode**, so a headless run can prove
geometry and counts but never a material. Renders need a real GL context — on a server that means
Xvfb plus `--rendering-driver opengl3`.

`check_scripts.gd` is the gate before a commit. It loads and reloads every `.gd` under `res://` and
prints `SCAN total=<n> bad=<m>`; a non-zero `bad` also sets exit code 1.

```gdscript
var err: int = s.reload()   # load() only reads; reload() actually parses
if err != OK:
    return "reload=%d" % err
```

## Anatomy of a probe

A probe parses, builds, and prints one line per fact — never a picture:

```gdscript
const RS := preload("res://re4/Re4Stage.gd")
const SL := preload("res://re4/StageLoader.gd")

func _run() -> void:
    var stage := SL.load_stage(PATH, {"blocks": true})
    var r := RS.build(stage, {"block_area_pos": START, "dedupe_overlap": -1})
    var root: Node3D = r["root"]
    get_root().add_child(root)     # without this global_transform is not updated
    await process_frame
```

**Add the tree first.** `global_transform` on a node that is not in a `SceneTree` is the identity,
so every AABB comes out around the origin. A whole column of "coordinates" once came out as
`(0.0, 1.9, 0.0)` for exactly this reason.

## Anatomy of a render

```gdscript
func _shot(cam: Camera3D, pos: Vector3, target: Vector3, fov: float, name: String) -> void:
    cam.fov = fov
    cam.look_at_from_position(pos, target, Vector3.UP)
    await process_frame
    await RenderingServer.frame_post_draw
    var img := get_root().get_texture().get_image()
    img.save_png(OUT + name)
```

`frame_post_draw` matters: `process_frame` alone can capture an empty frame, and a capture of a
black image is indistinguishable from a scene that really is black.

## Comparing images

A/B is a number, not an opinion:

```python
a = np.asarray(Image.open("full.png").convert("RGB"), dtype=np.int16)
b = np.asarray(Image.open("variant.png").convert("RGB"), dtype=np.int16)
d = np.abs(a - b)
print("mean=%.3f max=%d >8=%.2f%%" % (d.mean(), d.max(), (d.max(axis=2) > 8).mean() * 100))
```

A difference of `mean=0.137, >8=0.40%` means the change did nothing; `>8=85%` means one of the two
images is not the scene you think it is.

## Rules learned the hard way

1. **A number that looks impossible is a unit error.** `n_model=25344` for 99 works, or a coordinate
   of `4e23`, is a wrong offset or a wrong endianness — not an exotic file.
2. **Metres vs thousandths.** The BLK, the work records, the event packets and the SAT are all in
   thousandths of a metre. Multiply once, at the boundary.
3. **An AABB that contains a point does not mean the mesh covers it.** A `holds=true` test sent a
   search for a "black shell" in the wrong direction for several runs.
4. **Stop the `AnimationPlayer` before seeking.** Otherwise the capture is a frame or two late.
5. **Disable a track before overriding what it drives.** The player rewrites the value every frame.
6. **`ERROR: Condition "status < 0"` on start** and `Playback can only happen when a node is inside
   the scene tree` are noise unless they repeat: the first is a missing optional file, the second is
   an animation applied before the node entered the tree.
7. **A run costs 50–70 seconds**, more if textures have to decode. Batch probes: print every fact in
   one run instead of iterating.

## Useful probes

| Script | Answers |
| --- | --- |
| `probe_blocks.gd` | the block list and their counts |
| `probe_areahit.gd` | which area a point falls into, edge by edge |
| `probe_bridge_area.gd` | how many bridge modules survive the area filter |
| `probe_blades.gd` | meshes grouped by triangle count, with material and size |
| `probe_dark.gd` | mean texture brightness and mean vertex colour per mesh |
| `probe_twin2.gd` | duplicate geometry by AABB, in metres |
| `probe_first.gd` | the first camera key of an event, against the animation |
| `render_g103a.gd` | full vs no-shadow-cards, four frames |

## What a probe may not claim

A probe proves counts, offsets, materials and coordinates. It does not prove the picture matches the
game. That needs a render compared against a capture of the game itself — and when the two disagree,
the number wins only if it is measuring the same thing.

## Warnings

`tests/warnings.sh` lists the GDScript warnings the editor's Script tab would show, without the
editor: it walks every script once with `--debug`, which makes the analyzer print each hit with its
file and line.

```sh
sh tests/warnings.sh /path/to/godot            # what the editor shows, 227 hits on this project
sh tests/warnings.sh /path/to/godot audit skip # every code, including the ones off by default
```

`GDScript` exposes no warning list at runtime and a warning setting written while the engine runs is
not read back by the analyzer, so the editor mode uses `--debug` and the audit mode raises the codes
to `error` in a copy of `project.godot`. The audit run is loud — 9 000 hits, mostly `unsafe_*` — and
answers a different question: what the disabled codes would say.
