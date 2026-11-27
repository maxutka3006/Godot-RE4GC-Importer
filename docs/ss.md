# The interface set (`ss/`)

`ss/` in the debug build is the set of screens behind the HUD: the save and load screens, the
attaché case with its item list, the chapter cards, the file select and the message boxes. No room
and no event reads it, so no scene importer ever shows it — this folder is the only place it
surfaces, and it is the one archive group that is exported rather than built into a scene.

## What is in it

| Folder | Files | What it draws |
| --- | --- | --- |
| `ss/Item` | 416 | the item and weapon icons of the case, one archive per item |
| `ss/Cmn` | 134 | shared screens: the save/load background, the typewriter book, the glow, the damage diagram |
| `ss/Eng` | 82 | the English set: the chapter cards, the file select, the message boxes |

629 files, 80 MB. The names are opaque (`idm0db`, `cap20`, `itm00`) and the extension says what the
file *is*, not what it shows:

- `.tpl` — a bare palette, one or more images, no container around it;
- `.dat` — a container of tags, the same shape as the room archives;
- `.bin` — the geometry half of a screen (the book, the case lid) and its animation;
- `.eff` — particle definitions, no textures;
- `.uwf` — a HUD animation driven by sound, no textures either.

## What comes out

**Project → Tools → `RE4: Import GUI textures (ss folder)…`** takes the folder itself, walks the
tree and writes `res://imported/ss_tex/<folder>/<archive>/<archive>_<index>_<w>x<h>.png`. Measured
on the debug build's own copy:

```
archives=380  tpls=1025  images=2886  skipped=249  in 53 s
```

380 of the 629 files carry a readable TPL. The other 249 are the `.bin` half of a screen (its
`.tpl` sibling in the same folder holds the palette), the `.eff` particles and the `.uwf`
animations: they are skipped, and a folder is removed again when the file that made it left it
empty, so nothing empty lands in `imported/`. A `.tpl` and a `.bin` of one screen share a stem and
therefore a folder, which is intended — the geometry and its picture stay together.

Sizes, from the 2886 images:

| Pixels | Count | What |
| --- | --- | --- |
| 64×64 | 416 | item icons |
| 128×128 | 232 | larger icons, damage-diagram pieces |
| 66×48 | 183 | message-box glyph tiles |
| 16×24 | 165 | small numbers and arrows |
| 16×16 | 162 | cursors and corner pieces |
| 256×256 | 158 | the book, the map and the case background |
| 32×32 | 149 | case slots |
| 640×360 | 126 | chapter cards, one per chapter and language |

126 chapter cards at 640×360 out of 2886 images is the largest single group by area: that is what
the screen actually shows when the game changes chapters, and it is the reason the set is worth
exporting at all.

## What it does not fix

The black slots in a room import are **not** here, and this was measured rather than assumed: the
palette of `r100.das` decodes three slots as flat black (64×64 twice and 32×32 once, the count a
room probe reports as `empty_tex`), and `ss/` holds 416 and 149 images of exactly those sizes — all
of them item icons and case slots with a recognisable subject. Same size, different art: importing
`ss/` does not fill the gaps and must not be used to.

Two files also refuse to parse: `map_obj4d.dat` returns no readable TPL, while `map_obj3d.dat`
gives 142 `MAP` entries and exports fine.

## Scripting

`Re4Export.export_dir(dir, out_dir)` is the call behind the menu entry and returns
`{ok, error, archives, entries, tpls, images, skipped, files, errors}`; the same function is what
`tests/export_ss.gd` runs to produce the numbers above.
