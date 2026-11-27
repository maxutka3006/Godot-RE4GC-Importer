extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const TP = preload("res://re4/TplTexture.gd")

const IDS := [2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 36, 73, 90]

func _report(label: String, path: String) -> void:
	if not FileAccess.file_exists(path):
		print("C %s MISSING" % label)
		return
	var c: Dictionary = P.open_container(path)
	for e in c.get("entries", []):
		if str(e.get("tag", "")) != "SMD":
			continue
		var data: PackedByteArray = e.get("data", PackedByteArray())
		var smd: Dictionary = SL.parse_csmd(data)
		if not smd.get("ok", false):
			continue
		var tbl: int = int(smd["tpl_table"])
		var begin: int = tbl + P.be_u32(data, tbl)
		var pal: Array = TP.palette_textures(data.slice(begin, data.size()))
		if pal.size() < 21:
			continue
		var out := []
		for id in IDS:
			if id >= pal.size():
				out.append("%d:n/a" % id)
				continue
			var t = pal[id]
			if t == null:
				out.append("%d:null" % id)
				continue
			var img: Image = (t as Texture2D).get_image()
			var w: int = img.get_width()
			var h: int = img.get_height()
			var acc := 0.0
			var n := 0
			@warning_ignore("integer_division")
			for y in range(0, h, maxi(1, h / 8)):
				@warning_ignore("integer_division")
				for x in range(0, w, maxi(1, w / 8)):
					var cc: Color = img.get_pixel(x, y)
					acc += (cc.r + cc.g + cc.b) / 3.0
					n += 1
			out.append("%d:%dx%d m=%.3f" % [id, w, h, acc / maxf(1.0, float(n))])
		print("C %s smd=%d pal=%d | %s" % [label, int(e.index), pal.size(), " ".join(out)])
		return
	print("C %s no usable SMD" % label)

func _initialize() -> void:
	_report("r101", "/home/user/workspace/re4data/St1/r101.das")
	_report("r100retail", "/home/user/workspace/retail_r100/r100.das")
	_report("r100debug", "/home/user/workspace/re4data/St1/r100.das")
	quit()
