extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")
const TP = preload("res://re4/TplTexture.gd")

const DIR = "/home/user/workspace/re4data/St1/"

func _initialize() -> void:
	for n in ["r100_00.dat", "r100_01.dat", "r100_02.dat", "r100_03.dat", "r100_04.dat"]:
		var data: PackedByteArray = FileAccess.get_file_as_bytes(DIR + n)
		if data.is_empty():
			print("F %s unreadable" % n)
			continue
		var c: Dictionary = P.parse_container(data, n)
		if not c.get("ok", false):
			print("F %s container %s" % [n, c.get("error", "")])
			continue
		var tpls: int = 0
		for e in c.get("entries", []):
			if String(e.get("tag", "")) != "TPL":
				continue
			tpls += 1
			var t: Dictionary = TP.parse(e["data"])
			if not t.get("ok", false):
				print("TP %s #%d parse %s" % [n, tpls, t.get("error", "")])
				continue
			var list: Array = t.get("textures", [])
			var sizes: Array = []
			var stubs: int = 0
			var colors: Array = []
			for tex in list:
				var img: Image = TP.to_image(tex)
				if img == null:
					continue
				sizes.append("%dx%d" % [img.get_width(), img.get_height()])
				@warning_ignore("integer_division")
				var c0: Color = img.get_pixel(img.get_width() / 2, img.get_height() / 2)
				colors.append("%.2f" % ((c0.r + c0.g + c0.b) / 3.0))
				if c0.r < 0.01 and c0.g < 0.01 and c0.b < 0.01:
					stubs += 1
			print("TP %s texs=%d dark=%d sizes=%s lum=%s" % [n, list.size(), stubs, str(sizes), str(colors)])
	print("DONE")
	quit()
