extends SceneTree
## Dumps the whole palette of the retail r101 as PNGs and reports what the black slots hold:
## a black colour map, a zero alpha mask, or both.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const TP = preload("res://re4/TplTexture.gd")

const DAS := "/home/user/workspace/retail_r101/r101.das"
const OUT := "/home/user/workspace/frames/r101pal/"


func _initialize() -> void:
	var c: Dictionary = P.open_container(DAS)
	var data := PackedByteArray()
	var smd := {}
	for e in c.get("entries", []):
		if str(e.tag) == "SMD":
			data = e.data
			smd = SL.parse_csmd(data)
			break
	var tbl: int = int(smd["tpl_table"])
	var chunk: PackedByteArray = data.slice(tbl + P.be_u32(data, tbl), data.size())
	var desc: Dictionary = TP.parse(chunk)
	var items: Array = desc.get("textures", [])
	var written: int = TP.save_textures(chunk, OUT, "t")
	print("P written=%d textures=%d" % [written, items.size()])
	for i in items.size():
		var it: Dictionary = items[i]
		var img: Image = TP.to_image(it)
		var w: int = img.get_width()
		var h: int = img.get_height()
		var acc := 0.0
		var acca := 0.0
		var n := 0
		@warning_ignore("integer_division")
		for y in range(0, h, maxi(1, h / 8)):
			@warning_ignore("integer_division")
			for x in range(0, w, maxi(1, w / 8)):
				var cc: Color = img.get_pixel(x, y)
				acc += (cc.r + cc.g + cc.b) / 3.0
				acca += cc.a
				n += 1
		var m: float = acc / maxf(1.0, float(n))
		var a: float = acca / maxf(1.0, float(n))
		if m < 0.02 or i < 24:
			print("P i=%d %s %dx%d rgb=%.3f a=%.3f" % [i, str(it.get("fmt_name", "?")), w, h, m, a])
	quit()
