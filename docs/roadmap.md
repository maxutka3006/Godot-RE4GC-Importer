# Roadmap

What is open, in the order it makes sense to fix it. Each item says how it would be checked — a
change without a probe is a guess.

## 1. Dark geometry over lit surfaces

**Symptom.** Some scenes show near-black sheets over lit geometry — around the house in r100, over
the bridge in the perspective views.

**Ruled out so far, by measurement:**

- shadow cards (`albedo alpha 0.55`, `UNSHADED`): hiding all 52 soft meshes changes the frame by
  `mean = 0.137`, `>8 = 0.40 %` — visually nothing;
- dark textures: only two meshes carry one, both small slabs by the road, `tex = 0.068`;
- dark vertex colours: none (`dark_vcol = 0`);
- opaque materials with dark albedo: none — every opaque mesh has `alb = (1, 1, 1, 1)`.

**Still open:** 37 meshes have no texture at all and go through `material_untextured`, and the scene
has no ambient light, so any surface whose normal faces away from the sun renders as pure black.

**Next check.** One render with `ambient_light_source = AMBIENT_SOURCE_COLOR`, white, energy 1.0. If
the sheets lighten, it is lighting; if they stay black, their normals are flipped and `flip_normals`
in `MeshBuilder` is the place to look.

## 2. Lighting parity

The LIT records are read, but the ambient term, the fog falloff and the light masks are simplified.
The GameCube combines `matColor × vertex colour × texture` and adds no ambient of its own
(`trans.cpp`); a Godot scene without a `WorldEnvironment` is darker than the console's frame.

**Check.** Same camera, same cut, compare mean brightness of a floor patch and a wall patch against
a game capture.

## 3. Alpha and blend order

Soft shadow cards and `material_shadow` polys are drawn with a transparency pass instead of the
console's own order (blended after the scenery, depth test on, depth write off). `SCISSOR` is applied
only when the poly header's flag bit 4 is set — never by inspecting the texture.

**Window mirror (WIP).** `TexRenderMirror.gdshader` reproduces the `TexRender` pass: the game copies
the frame, draws the registered models into the copy and reprojects it onto the glass with
`C_MTXLightPerspective` / texgen `0x1E`, which is the screen position the shader samples as
`SCREEN_UV`. `mirror` follows the cuts that call `EvtTexRenderCamTrans` — r120: 0, 2 and 6. It is not
finished: the models the game registers with `TexRenderModAddOt` (r120: `pl0010`) are not resolved, so
the copy holds only what the camera already sees, and no frame has been matched against the game yet.

**Check.** A frame with and without the shadow cards, measured; then the same frame against the game.

## 4. Ground

- r101 has no block art for its terrain, so `sat_ground` generates it — the seam between generated
  ground and the room's own floor is visible.
- r100's ground is present but reads as absent in high wide shots, where everything floats over the
  clear colour.

**Check.** A ground-height probe versus the SAT bounds, and an aerial frame with `sat_collision` on.

## 5. Depth of field

`filters` produces a `CameraAttributesPractical` from `FocusZ` / `FocusLevel` / `FocusMode`. The
game's chain is more than that.

## 6. Character detail

- hair and jacket-tail physics are parameter-matched by eye; `hair_gravity` is a knob because one
  value does not suit every shot;
- holster strap is present but off: `testHolsterSetLeon` returns unless `pl_costume == 1`, and the
  story cutscenes play Leon in the jacket, which is the default costume;
- the alternate costumes are not implemented; the jacket is imported and its tails are simulated,
  and that simulation is the part that still needs work.

## 7. Streaming as a simulation

The importer builds a static block set from a point. The game streams: `block.cpp` and
`datactrl.cpp` keep a resident set in MRAM and move the rest to ARAM while the player walks. A
faithful `datactrl` would let a room be walked through and show the swap.

## 8. Room scripts

`SCD` is parsed only far enough to pick the alternate room state (`Room_flg` bit 10, `eff_country`).
Executing the room's script would open doors, triggers and item placement.

## 9. Not started

- GUI, HUD, inventory and menus — only their textures are exported;
- in-game text rendering (the `.fnt` exporter is the first step);
- ESF/EFF effects and particles;
- enemy and item logic;
- retail (non-debug) builds, Wii and later ports;
- stages other than `St1`'s first two rooms.

## Quality-of-life

- cache decoded palettes and BINs between runs — a full event with a room takes a while and most of
  it is decoding the same bytes;
- a `--verify` mode that prints a room's counts and exits, so a CI job can compare them;
- fold the ~600 probe scripts into a handful of parameterised ones.
