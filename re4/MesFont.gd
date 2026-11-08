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
static func to_bmfont(name: String, d: PackedByteArray, char_w: int, char_h: int, png_file: String, space_adv: int = 0) -> Dictionary:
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
	var cols: int = aw / char_w
	var cells: int = cols * (ah / char_h)
	var w: PackedByteArray = d.slice(int(head["width_off"]))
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
		var cy: int = (i / cols) * char_h
		body.append("char id=%d x=%d y=%d width=%d height=%d xoffset=%d yoffset=0 xadvance=%d page=0 chnl=15" % [
			0x80 + i, cx, cy, gw, char_h, 0, adv])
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
	var cols: int = aw / char_w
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
