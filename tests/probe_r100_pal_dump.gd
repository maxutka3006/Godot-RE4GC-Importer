extends SceneTree
## Dumps every palette slot of r100.das as a PNG plus a signature line, so the Dolphin texture
## dump can be matched against it outside the engine.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const TP = preload("res://re4/TplTexture.gd")

const DAS := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/r100pal/"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var c: Dictionary = P.open_container(DAS)
	if not c.get("ok", false):
		print("S open fail %s" % c.get("error", ""))
		quit()
		return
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
		print("S smd=%d slots=%d tpl_table=%d" % [int(e.index), pal.size(), tbl])
		for i in pal.size():
			if pal[i] == null:
				continue
			var img: Image = (pal[i] as Texture2D).get_image()
			var w: int = img.get_width()
			var h: int = img.get_height()
			var acc := 0.0
			var aa := 0.0
			var n := 0
			@warning_ignore("integer_division")
			for y in range(0, h, maxi(1, h / 16)):
				@warning_ignore("integer_division")
				for x in range(0, w, maxi(1, w / 16)):
					var cc: Color = img.get_pixel(x, y)
					acc += (cc.r + cc.g + cc.b) / 3.0
					aa += cc.a
					n += 1
			img.save_png(OUT + "slot_%03d_%dx%d.png" % [i, w, h])
			print("S i=%d %dx%d rgb=%.3f a=%.3f" % [i, w, h, acc / maxf(1.0, float(n)), aa / maxf(1.0, float(n))])
		continue
	quit()
