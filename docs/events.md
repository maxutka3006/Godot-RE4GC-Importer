# Events

An event (`.evd`) is a cutscene: a list of packets, a timeline of cuts, a camera motion per cut, and
the characters with their motions. `EvdImporter` follows `src/game/event.cpp` and
`src/game/cam_motion.cpp`.

## Cuts

Two packets create a cut:

- **packet 6, `ExePacket_Cam`** — names a camera motion bin. The cut lasts that motion's frame count
  (`CalMaxFrame`: `u16 maxFrame + 1`).
- **packet 8, `ExePacket_CamDammy`** — a cut with no camera data; its length is `val.no`.

The event's timeline is the cuts in packet order (`Event::CalMaxCut` counts them the same way).
r100s03 has **21 cuts**, each with its own camera animation `cutNN_cam_s03_NNN`, plus a merged `cuts`
animation: **1465 keys** on each of position, quaternion and fov, **48.88 s**.

## Camera

`CameraMotion::move()` evaluates four joints:

| Joint | Meaning | In Godot |
| --- | --- | --- |
| 0 | position | `Camera3D.position` |
| 1 | look-at point | the basis is built from it |
| 2 | roll | added to the basis |
| 3 | fov (radians) | `Camera3D.fov` in degrees |

The cuts animate the `Camera3D` node itself, so dragging the slider in the Animation panel moves the
view in the 3D viewport.

### Two traps

**The player must be stopped before seeking.** With the `AnimationPlayer` playing, a capture taken
right after `seek(0)` lands one or two frames later — the camera reported
`(-82.534, 1.009, -34.270)` where the key at `t = 0` says `(-82.547, 1.012, -34.243)`. Set
`speed_scale = 0.0` first; then the position matches the key to five decimals.

**The fov track overwrites the node every frame.** Applying a multiplier to `Camera3D.fov` after a
seek is silently undone (the first attempt printed `34.950 -> 34.950`). Disable the fov track first,
then set the value.

### `fov_gc` — console framing

The game projects at 4:3 (`camera.cpp:98`), and its fov track is the vertical angle of that frame. On
a 16:9 screen the plain value widens the view sideways. `fov_gc` keeps the height and shrinks the
angle to the cinesco band — rows 56..393 of 448 (`cinesco.cpp:78`) — so the picture is the console's
own, without black bars:

```
26.283 = 34.950 × 0.752
```

With that applied and the player paused at `t = 0`, a render of r100s03 matches the game's first
frame: same camera position, same framing, both feet in the same place.

### `split_cuts`

The last frame of a cut and the first frame of the next are neighbours on one track of `cuts`, so
Godot interpolates across the seam and at 60 fps shows one or two frames of a pose the game never
draws. `split_cuts` makes every cut its own animation counting from 0 s, and no span crosses a seam.

### `hold_cuts`

`split_cuts` has a cheaper sibling for a scene that keeps the whole event on one timeline. The cuts do
not touch: the last key of one shot and the first key of the next sit one frame apart, and the
timeline draws a straight line through that frame. In r120s00 cut 0 leaves the car at `x = +30` while
cut 1 opens with it at `x = -87`, so the frame between the shots shows a place the game never draws —
117 m of road in a thirtieth of a second.

On by default, `hold_cuts` repeats the previous cut's last sample 2 ms before every seam:

```
t = 19.0000   off: car -19.97    on: car +30.57
t = 19.0199   off: car -86.95    on: car -86.95
```

Two details it took to get right:

- **2 ms, not a hair.** A key 0.1 ms before the next one is close enough for Godot to merge the pair,
  and the merge keeps the *new* cut's key and drops the hold — the car then slides from the old shot
  into the second frame of the new one.
- **The model's place is a typed track.** `Characters/<name>:position` is `TYPE_POSITION_3D` (1), not
  `TYPE_VALUE` (0). A pass that only looked at value tracks held the camera and the bones and left
  every character gliding across the seam.


## Characters

A character is a `ModelData` BIN plus a motion:

- the **Parts** records carry a parent and a centre — they are the bones (`MakePartsList`,
  `setPartsParent`), parent `0xFF` meaning "hangs on the model";
- the **weight palette** names a *part index* for every vertex, so a vertex's bone is its part;
- a **motion** (`.fcv`) drives a subset of those parts, one joint per part index.

`Re4Character.build()` returns `{ok, error, root, skeleton, player, bones, tracks, surfaces}`.

The placement of each character comes from the event's `Pos` packets, not from the room.

### Part motion

A part bone is created without a rest pose, so its transform is the joint's absolute placement and
the motion track has to write absolute values. `add_motion` wrote each sample as a delta from the
first frame, which collapsed every joint driven by the `4/5…4/14` records into the skeleton origin.
On the r120 police car those records are the four wheels and the rear door: they gathered in one
heap in the middle of the body while the rest of the model looked right. `animation()` has always
written absolute values; `add_motion` now does the same.

### Face morphs

Godot drops a surface that carries more than one blend target, and every weight has to reach the
vertices anyway, so the morphs are evaluated on the CPU (`Re4Morph.gd`) instead of through
`ArrayMesh` blend shapes.

### Hair, jacket, holster

- **Hair** (`Re4Hair.gd`) — strands simulated on the CPU. `PenClothMove` is the game's own; gravity
  is exposed as `hair_gravity`, `1.0` being the game's value (`Gravity 15` in `pl_cloth.cpp`). It
  used to be `0.15`, which held a strand clear of Leon's left eye only while the roots were pinned;
  once the roots follow the game, the reduced pull left the fringe short of the forehead.
- **Coat** (`Re4Coat.gd`) — jacket tails, on by default.
- **Holster** (`Re4Holster.gd`) — off by default: `testHolsterSetLeon` returns unless
  `pl_costume == 1`, and the story cutscenes play Leon in the jacket.

### Weapon

`weapon` puts the weapon in hand. The weapon is a separate model with its own track, attached to a
hand bone.

## Room attached

The event file holds no room — only the name carries it: `r100s03` plays in `r100`. Both are in world
units already, so the room goes in at the origin with no offset.

A cutscene whose room came in without its light records renders almost black: the meshes are lit by
the environment alone. Hence `lights` (on) and `lit_fallback` (on, use the room's LIT when the
event's own `.lit` is missing).

## Depth of field

The cut's light environment carries `FocusZ`, `FocusLevel` and `FocusMode` (`Filter01Trans`). With
`filters` on, these become a `CameraAttributesPractical`. It is a usable stand-in, not the game's
filter chain.

## Sound

The event's wav goes in as an **Audio Playback Track** of the `cuts` animation, keyed at `0.0` — the
game starts the sound together with the first cut, not separately.

## Fade

The `.evd` carries no fade whatsoever: in the game the room script runs it (`FadeSetW` in
`r120.cpp` — `FadeSetW(2, 0, 0, 0)` on the first frame, `FadeSetW(0x80000002, 60, 0, 0)` at frame
120, `FadeSetW(2, 60, 0, 0)` on the cut that leaves the car), and the importer never runs SCD. So
the timings are typed into the import dialog, and all four options are **off by default**: the
importer cannot tell an event that fades from one that does not.

With `fade_in` on, the import adds a `CanvasLayer`/`Fade` holding a full-rect
`ColorRect`/`FadeRect` and one value track, `Fade/FadeRect:color:a`, on the same `cuts` animation
as the cameras: alpha 1 from 0 to `fade_in_start`, then linear to 0 over `fade_time`. `fade_out`
writes 0 → 1 over the last `fade_time` of the event. With both off there is no node and no track —
that is the case an import made with the defaults shows, and it is not a missing feature.

| event | `fade_in` | `fade_in_start` | `fade_time` | `fade_out` |
| --- | --- | --- | --- | --- |
| r120s00 | on | 4.0 (frame 120 at 29.97) | 2.0 (60 frames) | off |
| r120s01 | on | 0.0 | 5.005 (150 frames) | off |

The 29.97 timeline means 60 frames is 2.002 s and 150 is 5.005 s; the spins take seconds, so the
frame count has to be divided by hand.

## Checklist for comparing a cut against the game

1. `fps = 29.97`, `unit = 0.001`.
2. `speed_scale = 0.0` before `seek(t)`.
3. Disable the fov track before overriding `fov`.
4. `fov_gc` on if the reference is a 16:9 capture of the console's 4:3 frame.
5. `lights` on, otherwise everything is lit by the environment only.
6. Compare the camera position against the key at the same `t`, not by eye — the first frame of
   r100s03 is `(-82.5472, 1.0124, -34.2427)` with `fov 34.95`.
