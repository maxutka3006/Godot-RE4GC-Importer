# Licensing

Short version: **the code here is CC0. The game is not, and never becomes so.**

## This project

`re4/`, `addons/re4_importer/`, `tests/` and this documentation are released under **CC0 1.0
Universal** — the full text is in [../LICENSE](../LICENSE). You may copy, modify, redistribute and
sell this code, with or without attribution. Attribution is welcome but not required.

CC0 is compatible with everything that matters here: Godot is MIT (permissive), and a CC0 work can
be included in an MIT, GPL or proprietary project without adding conditions to it.

## Godot

Godot Engine is MIT-licensed. This is an **editor plugin**, not a fork: it adds scripts under
`addons/` and `re4/` and touches no engine code, so the MIT terms of the engine are untouched.

## The decompilation

The reference this work is built on is [adonis-singh/re4](https://github.com/adonis-singh/re4) — a
byte-identical decompilation of the GameCube debug build (`G4BE08`, 25.11.2004).

Its `LICENSE` file is CC0 1.0 with an explicit **scope note**: the dedication covers what was written
for that project — build scripts, `tools/`, `configure.py`, `config/`, and the documentation. It
**does not** cover the reconstructed game, SDK and middleware source under `src/` and `include/`;
that code is a reconstruction of software owned by Capcom, Nintendo and CRI Middleware and stays
their property.

What that means in practice:

- quoting a structure from `include/model.h` to explain a layout is research use of published
  reverse-engineering material;
- the CC0 dedication of *that* project does not grant rights to *this* project's users over Capcom's
  code, and it does not make the game's assets free;
- if you fork this importer, do not copy `src/` or `include/` of the decompilation into it and call
  the result CC0.

## The game

Everything inside the archives — models, textures, audio, scripts, the room data itself — belongs to
**Capcom**. None of it is in this repository. The importer reads files you already own, from wherever
you keep them; it has no bundled data, no sample assets and no fallbacks.

Do not:

- commit game archives to a fork;
- attach a rip to a release;
- ship a built scene that embeds the game's meshes and textures.

A `.tscn` produced by the importer references decoded textures as resources; treat those files as
game data, not as part of your project.

## CubeEvil4-Android

[Andiweli/CubeEvil4-Android](https://github.com/Andiweli/CubeEvil4-Android) — a native Android port of
the same prototype — was consulted for runtime behaviour (streaming, framing).

Its licence is not one document since version 1.0.0. The repository's root `LICENSE` keeps the
upstream decompilation's own tools, `configure.py`, `config/` and `docs/` under **CC0 1.0**, and
`port/LICENSE` puts everything written for the port — `port/android-decomp/`, the renderer, the
runtime, the patches, the build and check tools, and `port/docs/` — under **GPL-3.0-or-later**,
plus a section 7 permission that lets that code be combined with the reconstructed game and SDK
without pulling them into the GPL. Releases up to `0.99.18-rc` were published under CC0 1.0 and
stay that way for those copies; the switch does not retract rights already granted for them.

What that means here: nothing under `port/` may be copied into this CC0 project — a GPL file
cannot be relicensed as CC0, so a transcription would make the dedication of that file void. This
importer reimplements the console's layouts from the reconstructed headers and from the upstream
decompilation's CC0 tools; the port was read as a second opinion on behaviour, which is not
licensed. Keep it that way in contributions: describe the behaviour, write the code here.

## Publishing a fork

1. Keep `LICENSE` as it is.
2. Keep the [README](../README.md) sections on legal and assets.
3. Keep the game data out of the repository, the history and the releases.
4. If you change behaviour, say so in the README — the importer is a tool, and people compare its
   output against the game.
