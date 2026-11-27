extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const TP = preload("res://re4/TplTexture.gd")
const RS = preload("res://re4/Re4Stage.gd")

func _initialize() -> void:
	var path := "/home/user/workspace/re4data/St1/r101.das"
	if not FileAccess.file_exists(path):
		path = "/home/user/workspace/uploads/r101.das"
	var c: Dictionary = P.open_container(path)
	for e in c.get("entries", []):
		if str(e.get("tag", "")) != "SMD":
			continue
		var data: PackedByteArray = e.get("data", PackedByteArray())
		var smd: Dictionary = SL.parse_csmd(data)
		var tbl: int = int(smd["tpl_table"])
		var begin: int = tbl + P.be_u32(data, tbl)
		var pal: Array = TP.palette_textures(data.slice(begin, data.size()))
		var flat: Array = []
		var dims := {}
		for i in range(pal.size()):
			var t = pal[i]
			if t == null:
				flat.append(i)
				dims[i] = "null"
				continue
			var img: Image = (t as Texture2D).get_image()
			var w: int = img.get_width()
			var h: int = img.get_height()
			@warning_ignore("integer_division")
			var mid: Color = img.get_pixel(w / 2, h / 2)
			if RS._is_flat_black(t):
				flat.append(i)
				dims[i] = "%dx%d mid=(%.3f,%.3f,%.3f) a=%.2f" % [w, h, mid.r, mid.g, mid.b, mid.a]
		print("F pal=%d flat=%d ids=%s" % [pal.size(), flat.size(), str(flat)])
		for i in flat:
			print("F id=%d %s" % [i, str(dims[i])])
	quit()
