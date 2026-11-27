extends RefCounted
## RE4 `.fnt` (mes.cpp:336, 341): a four-byte offset to the TPL, a four-byte offset to the
## glyph width table, then the TPL itself. The width table holds two s8 per glyph, left and
## right, and the game draws the glyph between them and advances by `right - left`
## (mes.cpp:161). Glyph n is coded as `0x80 + n` (mes.cpp:67). This turns such a file into an
## AngelCode BMFont, which Godot reads with its own importer, so the game's text can be drawn
## by an ordinary Label instead of a bespoke renderer.
const TP := preload("res://re4/TplTexture.gd")

static func be32(d: PackedByteArray, p: int) -> int:
	if p < 0 or p + 4 > d.size():
		return -1
	return (d[p] << 24) | (d[p + 1] << 16) | (d[p + 2] << 8) | d[p + 3]

## Offsets and the width blob, without building anything.
## The Latin message font (`*_p.fnt`) is one atlas of 32 x 32 cells, and a cell is addressed by
## its index: `getCharCode()` in `mes.cpp` is `return data - 0x80`, so a message byte is the cell
## number plus 0x80. A plain Label, however, types real characters, so every cell that shows a
## known character also gets that character as a second id. Read off the atlas of
## `common_p.fnt`, cell 0 is empty and cell 1 starts the picture:
##   3..12 digits, 13..19 punctuation, 20 "," 21 "." 23 the ellipsis,
##   24 "(" 25 ")" 26 "!" 27 "?", 30 "~", 31 the star, 32 the long dash,
##   33..36 angle brackets and square brackets, 37..38 circled digits,
##   39..63 A..Y, 64 Z, 65..90 a..z, 91..105 the accented vowels through the circumflex set.
##   160 degree, 161 "¡", 162 "¿", 163 the apostrophe, 164 the trademark, 165 ";", 166 "#", 167 "@",
##   168..171 arrows, 172 the PTAS sign. Cell 22 holds a ring I could not name, so it keeps the
## game's own id. Cells 160..162 keep it too: "°" is 0xB0, "¡" 0xA1 and "¿" 0xBF, which are the
## game ids of cells 176, 161 and 191, so a plain character aliased to them would steal a cell.
## The punctuation run is one cell earlier than a first read of the atlas suggests: the glyph
## boxes of the width table put "(" on 24 and ")" on 25, which is where a mistyped label took ")"
## for "(" and drew the same shape for both.
const UNI_LATIN := {
	1: 0x25B6, 2: 0x25BD,
	3: 0x30, 4: 0x31, 5: 0x32, 6: 0x33, 7: 0x34, 8: 0x35, 9: 0x36, 10: 0x37, 11: 0x38, 12: 0x39,
	13: 0x3A, 14: 0x25, 15: 0x26, 16: 0x2B, 17: 0x2D, 18: 0x2F, 19: 0x3D,
	20: 0x2C, 21: 0x2E, 23: 0x2026, 24: 0x28, 25: 0x29, 26: 0x21, 27: 0x3F,
	28: 0x22, 29: 0x201D,
	30: 0x7E, 31: 0x2606,
	32: 0x2014, 33: 0x3C, 34: 0x3E, 35: 0x5B, 36: 0x5D, 37: 0x2460, 38: 0x2461,
	91: 0xE0, 92: 0xE8, 93: 0xEC, 94: 0xF2, 95: 0xF9,
	96: 0xC0, 97: 0xC8, 98: 0xCC, 99: 0xD2, 100: 0xD9,
	101: 0xE1, 102: 0xE9, 103: 0xED, 104: 0xF3, 105: 0xFA,
	106: 0xC2, 107: 0xCA, 108: 0xCE, 109: 0xD4, 110: 0xDB,
	163: 0x27,
	164: 0x2122, 165: 0x3B, 166: 0x23, 167: 0x40,
}


## Builds the cell map of the Latin atlas: the table above plus the two letter runs, A..Y at
## 39..63 and a..z at 65..90. The letters are built here rather than spelled out because a
## const dictionary cannot be filled by a loop.
static func uni_latin() -> Dictionary:
	var m: Dictionary = UNI_LATIN.duplicate()
	for i in 25:
		m[39 + i] = 0x41 + i
	for i in 26:
		m[65 + i] = 0x61 + i
	return m


static func parse(d: PackedByteArray) -> Dictionary:
	var res := {"ok": false, "error": "", "tpl_off": -1, "width_off": -1, "widths": 0}
	if d.size() < 8:
		res["error"] = "file is %d bytes, needs 8" % d.size()
		return res
	var tpl_off: int = be32(d, 0)
	var w_off: int = be32(d, 4)
	if tpl_off <= 0 or tpl_off >= d.size():
		res["error"] = "tpl offset %d is outside the file" % tpl_off
		return res
	if w_off <= 0 or w_off >= d.size():
		res["error"] = "width offset %d is outside the file" % w_off
		return res
	res["ok"] = true
	res["tpl_off"] = tpl_off
	res["width_off"] = w_off
	res["widths"] = d.size() - w_off
	return res

static func _s8(v: int) -> int:
	return v - 256 if v > 127 else v

## Builds the BMFont text and the atlas image. `png_file` is the name written into `page`.
static func to_bmfont(name: String, d: PackedByteArray, char_w: int, char_h: int, png_file: String, space_adv: int = 0, uni: Dictionary = {}) -> Dictionary:
	var res := {"ok": false, "error": "", "text": "", "glyphs": 0, "image": null,
		"atlas": Vector2i.ZERO, "advance_min": 0, "advance_max": 0, "codes": Vector2i.ZERO,
		"skipped": 0}
	var head: Dictionary = parse(d)
	if not head.get("ok", false):
		res["error"] = String(head.get("error", ""))
		return res
	var texs: Array = TP.palette_textures(d.slice(int(head["tpl_off"])))
	if texs.is_empty():
		res["error"] = "the tpl holds no image"
		return res
	var img: Image = (texs[0] as Texture2D).get_image()
	var aw: int = img.get_width()
	var ah: int = img.get_height()
	@warning_ignore("integer_division")
	var cols: int = aw / char_w
	@warning_ignore("integer_division")
	var cells: int = cols * (ah / char_h)
	var w: PackedByteArray = d.slice(int(head["width_off"]))
	@warning_ignore("integer_division")
	var n: int = mini(cells, w.size() / 2)
	if n <= 0:
		res["error"] = "no glyph: %d cells, %d width bytes" % [cells, w.size()]
		return res
	var body := PackedStringArray()
	var amin := 4096
	var amax := -4096
	var skipped := 0
	for i in n:
		var l: int = _s8(w[i * 2])
		var r: int = _s8(w[i * 2 + 1])
		var adv: int = r - l
		# An empty cell carries right <= left and takes no place on the line.
		if adv <= 0:
			skipped += 1
			continue
		var xoff: int = maxi(0, l)
		var gw: int = mini(adv, char_w - xoff)
		if gw <= 0:
			skipped += 1
			continue
		amin = mini(amin, adv)
		amax = maxi(amax, adv)
		var cx: int = (i % cols) * char_w + xoff
		@warning_ignore("integer_division")
		var cy: int = (i / cols) * char_h
		var line := "x=%d y=%d width=%d height=%d xoffset=%d yoffset=0 xadvance=%d page=0 chnl=15" % [
			cx, cy, gw, char_h, 0, adv]
		body.append("char id=%d %s" % [0x80 + i, line])
		# The id above is the one a message from the game asks for (byte - 0x80 = cell). The alias
		# below lets the same atlas answer a plain Label that types a real character. Game ids run
		# from 0x80 (cell 0) to 0x11F (cell 191), so a character may be aliased only below that
		# window or above it: 0xE9 is both "é" and cell 105, while "”" (0x201D) and "™" (0x2122)
		# sit far past the end and collide with nothing.
		if uni.has(i):
			var code: int = int(uni[i])
			if code < 0x80 or code > 0x11F:
				body.append("char id=%d %s" % [code, line])
		# Cell 163 holds the atlas's only apostrophe, and the art has no separate typographic
		# variant: the straight quote and the curly one point at the same picture.
		if i == 163:
			body.append("char id=8217 %s" % line)
	var out := PackedStringArray()
	out.append('info face="%s" size=%d bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=1,1' % [name, char_h])
	out.append("common lineHeight=%d base=%d scaleW=%d scaleH=%d pages=1 packed=0" % [char_h, char_h, aw, ah])
	out.append('page id=0 file="%s"' % png_file)
	# Space is not a glyph in the game: MesData.getSpaceWidth() gives 13 for JP and 8 otherwise.
	if space_adv > 0:
		body.append("char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance=%d page=0 chnl=15" % space_adv)
	out.append("chars count=%d" % body.size())
	for line in body:
		out.append(line)
	res["text"] = "\n".join(out) + "\n"
	res["image"] = img
	res["glyphs"] = body.size()
	res["skipped"] = skipped
	res["atlas"] = Vector2i(aw, ah)
	res["advance_min"] = amin
	res["advance_max"] = amax
	res["codes"] = Vector2i(0x80, 0x80 + n - 1)
	res["ok"] = true
	return res


## A plain bitmap font: one TPL image cut into fixed cells, every cell a glyph whose id is
## `first + index` and whose advance is the cell width. This is the debug printer's font, not a
## message font: eprintf.cpp:210 draws it as
## `c = Sp_char_ck(c) - 0x20; u = (c & 0x1F) * 8; v = ((c >> 5) & 7) * 16`, i.e. 8 x 16 cells
## over 32 columns, so etc/moji8.tpl (256 x 48) holds ASCII 0x20..0x7F and nothing else.
static func tpl_bmfont(name: String, img: Image, char_w: int, char_h: int, first: int,
		png_file: String) -> Dictionary:
	var res := {"ok": false, "error": "", "text": "", "glyphs": 0, "image": img,
		"atlas": Vector2i.ZERO, "codes": Vector2i.ZERO}
	var aw: int = img.get_width()
	var ah: int = img.get_height()
	@warning_ignore("integer_division")
	var cols: int = aw / char_w
	@warning_ignore("integer_division")
	var rows: int = ah / char_h
	if cols <= 0 or rows <= 0:
		res["error"] = "an image of %dx%d holds no %dx%d cell" % [aw, ah, char_w, char_h]
		return res
	# Space is an ordinary cell here and cell 0 carries ink, so drawing it puts a solid block
	# between words. A zero-size rect keeps the advance and draws nothing.
	var body := PackedStringArray()
	for r in rows:
		for c in cols:
			var id: int = first + r * cols + c
			if id == 32:
				body.append("char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance=%d page=0 chnl=15" % char_w)
				continue
			body.append("char id=%d x=%d y=%d width=%d height=%d xoffset=0 yoffset=0 xadvance=%d page=0 chnl=15" % [
				id, c * char_w, r * char_h, char_w, char_h, char_w])
	var out := PackedStringArray()
	out.append('info face="%s" size=%d bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=1,1' % [name, char_h])
	out.append("common lineHeight=%d base=%d scaleW=%d scaleH=%d pages=1 packed=0" % [char_h, char_h, aw, ah])
	out.append('page id=0 file="%s"' % png_file)
	out.append("chars count=%d" % body.size())
	for line in body:
		out.append(line)
	res["text"] = "\n".join(out) + "\n"
	res["glyphs"] = body.size()
	res["atlas"] = Vector2i(aw, ah)
	res["codes"] = Vector2i(first, first + body.size() - 1)
	res["ok"] = true
	return res
