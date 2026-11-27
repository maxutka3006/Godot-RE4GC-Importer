# Sound streams

The game keeps its music and its effects in two different shapes, and the importer has an entry
for each.

## One stream

`.capdsp` / `.snd` is a 0x80-byte header and its data. `Import sound (.capdsp / .sbb / .snd)…`
writes one wav per stream.

## An index and a body

`bgm/bio4str.hed` holds the header of every stream and `bgm/bio4bgm.sbb` (and `bio4evt.sbb`)
holds the samples. The .hed begins with two table offsets:

| offset | table |
|---|---|
| 0x00 | the streams that live in `bio4bgm.sbb` |
| 0x04 | the streams that live in `bio4evt.sbb` |

A table is `count`, `header size`, then `count` offsets — each pointing at a whole 0x80-byte CAPDSP
header inside the .hed itself. The header field at +0x1C is the ARAM address (`snd_drv.h:73`,
`u32 offset; // 0x1C ARAM buffer address`), and inside a bank file that address is the byte offset
of the samples.

The samples run `((nibbles / 2) / 0x4000) * 0x4000 + 0x4000` bytes per channel: whole 0x4000-sample
frames plus one frame of slack, doubled for stereo (`str-extract.py` in bio-tools, `snd_str0.cpp`
in the game).

`Import sound banks (a folder with .hed)…` takes the folder and pairs every table with the bank
that holds **all** of its addresses. The names are not trusted for this: with `bio4evt.sbb` absent
its 240 streams are dropped instead of being cut out of the wrong bank.

Measured on the debug build's own `bgm` folder:

| index | bank | streams | length |
|---|---|---|---|
| `bio4str.hed` table 0 | `bio4bgm.sbb` | 64 | 3782.5 s |
| `bio4str.hed` table 1 | — (no `bio4evt.sbb`) | 240, only 133 would fit the bgm bank | — |

The decoded wavs match their headers to the hundredth of a second: 8.62 s, 51.71 s and 7.69 s for
the first three, stereo 32 kHz, peak near full scale.

## What is not a stream

`doorse.hed` + `doorse.dat` and `bio4midi.hed` + `bio4midi.dat` are a different shape: the `.dat`
is a chain of `cab6be20` blocks and the `.hed` is a table of block offsets. No CAPDSP header exists
anywhere inside either one — a scan of all 588 224 and 9 647 776 bytes finds not a single valid one.
So the doors and the MIDI instrument samples do not go through this path, and their format is
still open.

## The MIDI sample banks

`bio4midi.hed` + `bio4midi.dat` hold the samples the sequencer plays, and neither file carries a
single 0x80-byte CAPDSP header: a stream scanner finds nothing in them, and that is correct.

`include/dolphin/syn.h` names both records and gives their exact sizes:

```c
typedef struct WTSAMPLE {   /* 0x00 */ u16 format;   u16 sampleRate;
                            /* 0x04 */ u32 offset;   u32 length;
                            /* 0x0C */ u16 adpcmIndex; } WTSAMPLE;   /* 16 bytes */
typedef struct WTADPCM  {   /* 0x00 */ u16 a[8][2];
                            /* 0x20 */ u16 gain, pred_scale, yn1, yn2,
                                            loop_pred_scale, loop_yn1, loop_yn2; } WTADPCM;  /* 46 */
```

`bio4midi.hed` is a plain list of 32-bit offsets. Index 0 is a real offset even when it is zero —
the first bank starts at the head of the file — and later zeros are holes. `.dat` is a chain of
`cab6be20` blocks, one per bank: `+0x2C` the offset of the block's info, `+0x4C` the offset of its
stream, both from the block start. Inside the info, `+0x20` and `+0x24` point at the two tables,
both counted from `info + 16`:

| table | step | fields |
|---|---|---|
| records | 16 | rate, offset in nibbles, samples, `adpcmIndex` |
| coefficients | 46 | 16 × `s16`, then gain, predictor/scale and the two history words |
| data | — | from the stream offset, `offset / 2` bytes, frames of 8 bytes and 14 samples |

The step matters: at 48 bytes every set after the first is shifted by one coefficient and half the
bank decodes to noise — 60 of 121 records clipped above 1 % that way, against 0.00 % at 46.

The entry's own number is not its coefficient index; `adpcmIndex` is, and `snd_iss3.cpp:107-108`
reads it the same way at runtime (`axv->adp = offsetAdpcmContext + smp->adpcmIndex`).

Measured on the retail pair: **17 banks, 121 records, 512.81 s**, rates 22 050, 32 000 and 44 100 Hz,
no record clipping and six that are silent by design.

The menu entry is `RE4: Import MIDI sample banks (a folder with bio4midi.hed)…`; it writes
`midi_b<bank>_s<record>.wav` under `res://audio/re4/midi/`.

## The screen sounds

`ss/Cmn/title.snd` and `ss/Eng/title.snd` are neither streams nor pairs: each is a single
`cab6be20` block that keeps its samples without any CAPDSP header — the shape `doorse.dat` has,
with the tables laid out differently.

| what | where |
|---|---|
| records | a run of 16-byte rows whose first field is a rate the game uses (22 050 / 32 000 / 44 100); the run ends at the first row that is not one |
| coefficients | right after the run, 46 bytes per set, picked by `record[3] >> 16` |
| samples | at `size - sum(frames)`, a frame being 8 bytes and 14 samples |

The stream start is **computed, not read**: the block header's own `+0x44` and `+0x4C` are two
bytes short of it on `title.snd` (780 374 against 780 376), and trusting them puts every frame
half a sample off, which decodes to 40–47 % clipped. The record table is found by the rate it
starts with rather than by an offset field, because `doorse` and `title.snd` do not agree on
which field holds it.

Measured: `Cmn/title.snd` — 9 streams, 42.68 s (the two halves of the title voice, an ambient
drone, two short effects and one interface hit); `Eng/title.snd` — 4 streams, 19.71 s. All 13
decode at 0.00 % clipping.

The menu entry is `RE4: Import screen sounds (a folder with .snd)…`; it walks the `ss` tree and
writes `<folder>_<stem>_<nn>.wav` under `res://audio/re4/ui/`.
