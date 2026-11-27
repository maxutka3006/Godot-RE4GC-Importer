@tool
class_name Re4Tpl
extends RefCounted
## TPL palette parser and texture decoder, step 4 of the importer: a port of tools/motion/gxtex.py,
## widened to the whole GameCube GX texture set and to CLUT (colour-indexed) textures.
##
## On the disc a palette is a list of GameCube textures: the header gives the version and the count,
## then a table of (texture header offset, CLUT offset) pairs. A texture header holds the height and
## width, the GX format, the data offset, the wrap modes, the filter modes and the LOD range; a CLUT
## header holds the entry count, the TLUT format and the table offset. Texels are tiled in 32-byte
## tiles (64 for RGBA8): 8x8 for the 4bpp formats, 8x4 for the 8bpp ones, 4x4 for the 16bpp ones.
## Tiles are row-major, texels row-major inside a tile.
##
## Every format decodes to RGBA8. CLUT textures look their texels up in the palette the entry
## carries; a texel past the end of the palette comes out transparent instead of stopping the parse.

const TPL_VERSION := 0x0020AF30

# GX texture formats (GXTexFmt)
const FMT_I4 := 0
const FMT_I8 := 1
const FMT_IA4 := 2
const FMT_IA8 := 3
const FMT_RGB565 := 4
const FMT_RGB5A3 := 5
const FMT_RGBA8 := 6
const FMT_C4 := 8
const FMT_C8 := 9
const FMT_C14X2 := 10
const FMT_CMPR := 14

const FMT_NAMES := {
	FMT_I4: "I4", FMT_I8: "I8", FMT_IA4: "IA4", FMT_IA8: "IA8",
	FMT_RGB565: "RGB565", FMT_RGB5A3: "RGB5A3", FMT_RGBA8: "RGBA8",
	FMT_C4: "C4", FMT_C8: "C8", FMT_C14X2: "C14X2", FMT_CMPR: "CMPR",
}

# GX TLUT formats (GXTlutFmt)
const PAL_IA8 := 0
const PAL_RGB565 := 1
const PAL_RGB5A3 := 2

const PAL_NAMES := {PAL_IA8: "IA8", PAL_RGB565: "RGB565", PAL_RGB5A3: "RGB5A3"}

## The formats whose texels are palette indices rather than colours.
const CLUT_FORMATS := [FMT_C4, FMT_C8, FMT_C14X2]


static func be16(d: PackedByteArray, p: int) -> int:
	return (d[p] << 8) | d[p + 1]


static func be32(d: PackedByteArray, p: int) -> int:
	return (d[p] << 24) | (d[p + 1] << 16) | (d[p + 2] << 8) | d[p + 3]


## Tile width and height of a format; (0, 0) for a format GX does not have.
static func tile_dims(fmt: int) -> Vector2i:
	match fmt:
		FMT_I4, FMT_C4, FMT_CMPR:
			return Vector2i(8, 8)
		FMT_I8, FMT_IA4, FMT_C8:
			return Vector2i(8, 4)
		FMT_IA8, FMT_RGB565, FMT_RGB5A3, FMT_RGBA8, FMT_C14X2:
			return Vector2i(4, 4)
	return Vector2i(0, 0)


## Bits per texel of a format.
static func bits_per_texel(fmt: int) -> int:
	match fmt:
		FMT_I4, FMT_C4, FMT_CMPR:
			return 4
		FMT_I8, FMT_IA4, FMT_IA8, FMT_C8:
			return 8
		FMT_RGB565, FMT_RGB5A3, FMT_C14X2:
			return 16
		FMT_RGBA8:
			return 32
	return 0


## Bytes of the base level of a texture of this format and size.
static func base_size(fmt: int, w: int, h: int) -> int:
	var t := tile_dims(fmt)
	if t.x == 0:
		return 0
	var tile_bytes := 64 if fmt == FMT_RGBA8 else 32
	@warning_ignore("integer_division")
	return ((w + t.x - 1) / t.x) * ((h + t.y - 1) / t.y) * tile_bytes


# ---------------------------------------------------------------------------- parsing

## Parses a TPL entry: {ok, error, textures: [{index, width, height, fmt, fmt_name, wrap_s, wrap_t,
## min_lod, max_lod, data, clut, pal_fmt, pal_fmt_name, pal_count, palette}]}.
## `palette` is an Array[Color] for a CLUT texture and empty otherwise.
static func parse(d: PackedByteArray) -> Dictionary:
	var res := {"ok": false, "error": "", "textures": []}
	if d.size() < 12:
		res.error = "TPL: %d bytes is shorter than the header" % d.size()
		return res
	var version := be32(d, 0)
	var count := be32(d, 4)
	var ofs := be32(d, 8)
	if version != TPL_VERSION:
		res.error = "TPL: version %x" % version
		return res
	if count > 0x1000 or ofs + 8 * count > d.size():
		res.error = "TPL: %d textures at %x do not fit in %d bytes" % [count, ofs, d.size()]
		return res
	for i in count:
		var th := be32(d, ofs + 8 * i)
		var clut := be32(d, ofs + 8 * i + 4)
		if th + 36 > d.size():
			res.error = "TPL: texture %d header at %x is past the end" % [i, th]
			return res
		var h := be16(d, th)
		var w := be16(d, th + 2)
		var fmt := be32(d, th + 4)
		var data := be32(d, th + 8)
		if d[th + 35] != 0:
			res.error = "TPL: texture %d header is relocated (memory image)" % i
			return res
		var tex := {"index": i, "width": w, "height": h, "fmt": fmt,
				"fmt_name": FMT_NAMES.get(fmt, "?"), "wrap_s": be32(d, th + 12),
				"wrap_t": be32(d, th + 16), "min_lod": int(d[th + 33]), "max_lod": int(d[th + 34]),
				"clut": clut != 0, "pal_fmt": -1, "pal_fmt_name": "", "pal_count": 0, "palette": []}
		if clut != 0:
			var pal := _parse_clut(d, clut, i)
			if not pal.ok:
				res.error = pal.error
				return res
			tex.pal_fmt = pal.fmt
			tex.pal_fmt_name = pal.fmt_name
			tex.pal_count = pal.count
			tex.palette = pal.entries
		elif CLUT_FORMATS.has(fmt):
			res.error = "TPL: texture %d is %s but has no CLUT" % [i, FMT_NAMES[fmt]]
			return res
		var size := base_size(fmt, w, h)
		if size == 0:
			res.error = "TPL: texture %d format %d is not supported" % [i, fmt]
			return res
		if data + size > d.size():
			res.error = "TPL: texture %d data at %x + %x runs past the palette (%x)" % [i, data, size, d.size()]
			return res
		tex.data = d.slice(data, data + size)
		res.textures.append(tex)
	res.ok = true
	return res


## The CLUT header at `p`: u16 entry count, u16 unpacked, u32 TLUT format, u32 table offset.
static func _parse_clut(d: PackedByteArray, p: int, index: int) -> Dictionary:
	var out := {"ok": false, "error": "", "fmt": -1, "fmt_name": "", "count": 0, "entries": []}
	if p + 12 > d.size():
		out.error = "TPL: texture %d CLUT header at %x is past the end" % [index, p]
		return out
	var count := be16(d, p)
	# CLUTHeader: u16 numEntries, u8 unpacked, u8 pad8 (include/tpl.h), the rest is the TLUT format
	var unpacked := int(d[p + 2])
	var fmt := be32(d, p + 4)
	var ofs := be32(d, p + 8)
	if unpacked != 0:
		out.error = "TPL: texture %d CLUT header is relocated (memory image)" % index
		return out
	if not PAL_NAMES.has(fmt):
		out.error = "TPL: texture %d TLUT format %d is not a GX TLUT format" % [index, fmt]
		return out
	if count == 0 or ofs + count * 2 > d.size():
		out.error = "TPL: texture %d CLUT of %d entries at %x does not fit" % [index, count, ofs]
		return out
	var entries: Array[Color] = []
	entries.resize(count)
	for i in count:
		var v := be16(d, ofs + i * 2)
		match fmt:
			PAL_RGB565:
				entries[i] = _rgb565_color(v)
			PAL_RGB5A3:
				entries[i] = _rgb5a3_color(v)
			_:
				entries[i] = _ia8_color(v)
	out.ok = true
	out.fmt = fmt
	out.fmt_name = PAL_NAMES[fmt]
	out.count = count
	out.entries = entries
	return out


# ---------------------------------------------------------------------------- decoding

## Decodes one texture entry into an RGBA8 image (tile padding of the base level is cropped away).
static func to_image(tex: Dictionary) -> Image:
	var w: int = tex.width
	var h: int = tex.height
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var d: PackedByteArray = tex.data
	var pal: Array = tex.get("palette", [])
	match tex.fmt:
		FMT_I4:
			_i4(d, w, h, img)
		FMT_I8:
			_i8(d, w, h, img)
		FMT_IA4:
			_ia4(d, w, h, img)
		FMT_IA8:
			_ia8(d, w, h, img)
		FMT_RGB565:
			_rgb565(d, w, h, img)
		FMT_RGB5A3:
			_rgb5a3(d, w, h, img)
		FMT_RGBA8:
			_rgba8(d, w, h, img)
		FMT_C4:
			_indexed(d, w, h, img, 4, pal)
		FMT_C8:
			_indexed(d, w, h, img, 8, pal)
		FMT_C14X2:
			_indexed(d, w, h, img, 16, pal)
		FMT_CMPR:
			_cmpr(d, w, h, img)
	return img


static func to_texture(tex: Dictionary) -> ImageTexture:
	return ImageTexture.create_from_image(to_image(tex))


static func _i4(d: PackedByteArray, w: int, h: int, img: Image) -> void:
	var n := 0
	for ty in range(0, h, 8):
		for tx in range(0, w, 8):
			# one 8x8 tile: 32 bytes, two nibbles per byte, row-major
			for k in 64:
				@warning_ignore("integer_division")
				var b: int = d[n * 32 + k / 2]
				var v: int = (b >> 4) if (k % 2) == 0 else (b & 0x0F)
				var x := tx + (k % 8)
				@warning_ignore("integer_division")
				var y := ty + (k / 8)
				if x < w and y < h:
					# intensity, not opacity: the reference decoder fills all four channels with it
					var c := v * 0x11
					img.set_pixel(x, y, Color8(c, c, c, c))
			n += 1


static func _i8(d: PackedByteArray, w: int, h: int, img: Image) -> void:
	var n := 0
	for ty in range(0, h, 4):
		for tx in range(0, w, 8):
			# one 8x4 tile: 32 bytes, one intensity byte per texel
			for k in 32:
				var x := tx + (k % 8)
				@warning_ignore("integer_division")
				var y := ty + (k / 8)
				if x < w and y < h:
					var v: int = d[n * 32 + k]
					img.set_pixel(x, y, Color8(v, v, v, v))
			n += 1


static func _ia4(d: PackedByteArray, w: int, h: int, img: Image) -> void:
	var n := 0
	for ty in range(0, h, 4):
		for tx in range(0, w, 8):
			# one 8x4 tile: 32 bytes, the intensity in the high nibble, the alpha in the low one
			for k in 32:
				var x := tx + (k % 8)
				@warning_ignore("integer_division")
				var y := ty + (k / 8)
				if x < w and y < h:
					var b: int = d[n * 32 + k]
					var i := (b >> 4) * 0x11
					var a := (b & 0x0F) * 0x11
					img.set_pixel(x, y, Color8(i, i, i, a))
			n += 1


static func _ia8(d: PackedByteArray, w: int, h: int, img: Image) -> void:
	var n := 0
	for ty in range(0, h, 4):
		for tx in range(0, w, 4):
			# one 4x4 tile: 32 bytes, (alpha, intensity) per texel
			for k in 16:
				var a: int = d[n * 32 + k * 2]
				var i: int = d[n * 32 + k * 2 + 1]
				var x := tx + (k % 4)
				@warning_ignore("integer_division")
				var y := ty + (k / 4)
				if x < w and y < h:
					img.set_pixel(x, y, Color8(i, i, i, a))
			n += 1


static func _rgb565(d: PackedByteArray, w: int, h: int, img: Image) -> void:
	var n := 0
	for ty in range(0, h, 4):
		for tx in range(0, w, 4):
			# one 4x4 tile: 32 bytes, one big-endian 5-6-5 word per texel
			for k in 16:
				var x := tx + (k % 4)
				@warning_ignore("integer_division")
				var y := ty + (k / 4)
				if x < w and y < h:
					img.set_pixel(x, y, _rgb565_color(be16(d, n * 32 + k * 2)))
			n += 1


static func _rgb5a3(d: PackedByteArray, w: int, h: int, img: Image) -> void:
	var n := 0
	for ty in range(0, h, 4):
		for tx in range(0, w, 4):
			# one 4x4 tile: 32 bytes, one word per texel, the top bit picks 5-5-5 or 3-4-4-4
			for k in 16:
				var x := tx + (k % 4)
				@warning_ignore("integer_division")
				var y := ty + (k / 4)
				if x < w and y < h:
					img.set_pixel(x, y, _rgb5a3_color(be16(d, n * 32 + k * 2)))
			n += 1


static func _rgba8(d: PackedByteArray, w: int, h: int, img: Image) -> void:
	var n := 0
	for ty in range(0, h, 4):
		for tx in range(0, w, 4):
			# one 4x4 tile: 64 bytes, first the (alpha, red) pairs of all 16 texels, then (green, blue)
			for k in 16:
				var x := tx + (k % 4)
				@warning_ignore("integer_division")
				var y := ty + (k / 4)
				if x < w and y < h:
					var o := n * 64 + k * 2
					var a: int = d[o]
					var r: int = d[o + 1]
					var g: int = d[o + 32]
					var b: int = d[o + 33]
					img.set_pixel(x, y, Color8(r, g, b, a))
			n += 1


## C4 (4 bits, 8x8), C8 (8 bits, 8x4) and C14X2 (16 bits, 4x4, low 14 bits) look their texels up
## in the palette. `bits` is the width of the index on the disc.
static func _indexed(d: PackedByteArray, w: int, h: int, img: Image, bits: int, pal: Array) -> void:
	var clear := Color(0, 0, 0, 0)
	match bits:
		4:
			var n := 0
			for ty in range(0, h, 8):
				for tx in range(0, w, 8):
					for k in 64:
						@warning_ignore("integer_division")
						var b: int = d[n * 32 + k / 2]
						var idx: int = (b >> 4) if (k % 2) == 0 else (b & 0x0F)
						var x := tx + (k % 8)
						@warning_ignore("integer_division")
						var y := ty + (k / 8)
						if x < w and y < h:
							img.set_pixel(x, y, pal[idx] if idx < pal.size() else clear)
					n += 1
		8:
			var n8 := 0
			for ty in range(0, h, 4):
				for tx in range(0, w, 8):
					for k in 32:
						var idx: int = d[n8 * 32 + k]
						var x := tx + (k % 8)
						@warning_ignore("integer_division")
						var y := ty + (k / 8)
						if x < w and y < h:
							img.set_pixel(x, y, pal[idx] if idx < pal.size() else clear)
					n8 += 1
		_:
			var n16 := 0
			for ty in range(0, h, 4):
				for tx in range(0, w, 4):
					for k in 16:
						# a C14X2 texel is 14 bits wide: the two top bits are not an index
						var idx := be16(d, n16 * 32 + k * 2) & 0x3FFF
						var x := tx + (k % 4)
						@warning_ignore("integer_division")
						var y := ty + (k / 4)
						if x < w and y < h:
							img.set_pixel(x, y, pal[idx] if idx < pal.size() else clear)
					n16 += 1


static func _cmpr(d: PackedByteArray, w: int, h: int, img: Image) -> void:
	@warning_ignore("integer_division")
	var cols := (w + 7) / 8
	@warning_ignore("integer_division")
	var rows := (h + 7) / 8
	var n := 0
	for ty in rows:
		for tx in cols:
			# an 8x8 tile is four 4x4 blocks: top-left, top-right, bottom-left, bottom-right
			for b in 4:
				var o := (n * 4 + b) * 8
				var c0 := be16(d, o)
				var c1 := be16(d, o + 2)
				var pal := _palette(c0, c1)
				var bx := tx * 8 + (b % 2) * 4
				@warning_ignore("integer_division")
				var by := ty * 8 + (b / 2) * 4
				for row in 4:
					var byte: int = d[o + 4 + row]
					for col in 4:
						var idx: int = (byte >> (6 - 2 * col)) & 3
						var x := bx + col
						var y := by + row
						if x < w and y < h:
							img.set_pixel(x, y, pal[idx])
			n += 1


# ---------------------------------------------------------------------------- encoding

## Texture bytes of an RGBA8 image, for the lossless formats. The size must be a multiple of the
## tile, as on the disc: the caller pads before calling.
static func encode(fmt: int, img: Image) -> PackedByteArray:
	var w := img.get_width()
	var h := img.get_height()
	var t := tile_dims(fmt)
	if t.x == 0 or w % t.x != 0 or h % t.y != 0:
		return PackedByteArray()
	var out := PackedByteArray()
	out.resize(base_size(fmt, w, h))
	var n := 0
	for ty in range(0, h, t.y):
		for tx in range(0, w, t.x):
			for k in t.x * t.y:
				var x := tx + (k % t.x)
				@warning_ignore("integer_division")
				var y := ty + (k / t.x)
				var c := img.get_pixel(x, y)
				var o := n * (64 if fmt == FMT_RGBA8 else 32)
				match fmt:
					FMT_I4:
						var v := int(c.r8) >> 4
						if (k % 2) == 0:
							@warning_ignore("integer_division")
							out[o + k / 2] = v << 4
						else:
							@warning_ignore("integer_division")
							out[o + k / 2] = out[o + k / 2] | v
					FMT_I8:
						out[o + k] = int(c.r8)
					FMT_IA4:
						out[o + k] = ((int(c.r8) >> 4) << 4) | (int(c.a8) >> 4)
					FMT_IA8:
						out[o + k * 2] = int(c.a8)
						out[o + k * 2 + 1] = int(c.r8)
					_:
						return PackedByteArray()
			n += 1
	return out


# ---------------------------------------------------------------------------- conversion helpers

static func _palette(c0: int, c1: int) -> Array:
	# the interpolation runs on 0..255 integers: Color8 takes bytes, not the 0..1 channels
	var r0 := _rgb565_color(c0)
	var r1 := _rgb565_color(c1)
	var four := c0 > c1
	var p2: Color
	var p3: Color
	if four:
		p2 = Color8((r1.r8 * 3 + r0.r8 * 5) >> 3, (r1.g8 * 3 + r0.g8 * 5) >> 3, (r1.b8 * 3 + r0.b8 * 5) >> 3)
		p3 = Color8((r0.r8 * 3 + r1.r8 * 5) >> 3, (r0.g8 * 3 + r1.g8 * 5) >> 3, (r0.b8 * 3 + r1.b8 * 5) >> 3)
	else:
		p2 = Color8((r0.r8 + r1.r8) >> 1, (r0.g8 + r1.g8) >> 1, (r0.b8 + r1.b8) >> 1)
		p3 = Color8(0, 0, 0, 0)
	return [r0, r1, p2, p3]


## A 5-6-5 word: 5 and 6 bit channels widened to 8 bits by repeating their top bits.
static func _rgb565_color(c: int) -> Color:
	var r := (c >> 11) & 0x1F
	var g := (c >> 5) & 0x3F
	var b := c & 0x1F
	return Color8(((r << 3) | (r >> 2)), ((g << 2) | (g >> 4)), ((b << 3) | (b >> 2)))


## A 5-5-5-1 or 4-4-4-3 word: the top bit set means opaque 5-5-5, clear means 3-4-4-4 with alpha.
static func _rgb5a3_color(c: int) -> Color:
	if (c & 0x8000) != 0:
		var r5 := (c >> 10) & 0x1F
		var g5 := (c >> 5) & 0x1F
		var b5 := c & 0x1F
		return Color8((r5 << 3) | (r5 >> 2), (g5 << 3) | (g5 >> 2), (b5 << 3) | (b5 >> 2))
	var a3 := (c >> 12) & 0x07
	var r4 := (c >> 8) & 0x0F
	var g4 := (c >> 4) & 0x0F
	var b4 := c & 0x0F
	return Color8((r4 << 4) | r4, (g4 << 4) | g4, (b4 << 4) | b4, (a3 << 5) | (a3 << 2) | (a3 >> 1))


## A 16-bit TLUT entry: alpha in the high byte, intensity in the low one.
static func _ia8_color(c: int) -> Color:
	var a := (c >> 8) & 0xFF
	var i := c & 0xFF
	return Color8(i, i, i, a)


# ---------------------------------------------------------------------------- entry points

## All textures of a palette as {ok, error, textures: [{index, width, height, fmt, fmt_name, image}]}.
static func palette_images(d: PackedByteArray) -> Dictionary:
	var res := parse(d)
	if not res.ok:
		return res
	var out: Array = []
	for t in res.textures:
		out.append({"index": t.index, "width": t.width, "height": t.height, "fmt": t.fmt,
				"fmt_name": t.fmt_name, "clut": t.clut, "pal_fmt_name": t.pal_fmt_name,
				"image": to_image(t)})
	return {"ok": true, "error": "", "textures": out}


## All textures of a palette as ImageTextures, in the order the parts index them.
static func palette_textures(d: PackedByteArray) -> Array:
	var res := palette_images(d)
	var out: Array = []
	if not res.ok:
		return out
	for t in res.textures:
		out.append(ImageTexture.create_from_image(t.image))
	return out


## Writes every texture of the palette as a PNG next to `dir`, named `<stem>_<index>_<fmt>.png`.
## Returns the number of files written (0 when the palette does not parse).
static func save_textures(d: PackedByteArray, dir: String, stem: String = "tex") -> int:
	var res := parse(d)
	if not res.ok:
		return 0
	var written := 0
	for t in res.textures:
		var img := to_image(t)
		var path := dir.path_join("%s_%02d_%s.png" % [stem, t.index, t.fmt_name])
		if img.save_png(path) == OK:
			written += 1
	return written
