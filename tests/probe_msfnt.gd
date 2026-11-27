extends SceneTree
## What `font/common_p.fnt` holds: the two offsets, the TPL image, and the width pair of every
## cell, so the atlas can be looked at and the advance checked against the game.

const MF = preload("res://re4/MesFont.gd")
const TP = preload("res://re4/TplTexture.gd")
const DIR := "/home/user/workspace/re4data/font/"
const OUT := "/home/user/workspace/frames/msfnt/"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for f in ["common_p.fnt", "common_j.fnt"]:
		var d: PackedByteArray = FileAccess.get_file_as_bytes(DIR + f)
		if d.size() < 8:
			print("F %s нет (%d байт)" % [f, d.size()])
			continue
		var head: Dictionary = MF.parse(d)
		var tpl_off: int = int(head.get("tpl_off", 0))
		var w_off: int = int(head.get("width_off", 0))
		var texs: Array = TP.palette_textures(d.slice(tpl_off))
		print("F %s size=%d tpl=%#x width=%#x texs=%d" % [f, d.size(), tpl_off, w_off, texs.size()])
		if texs.is_empty():
			continue
		var img: Image = (texs[0] as Texture2D).get_image()
		print("F   atlas=%dx%d fmt=%d" % [img.get_width(), img.get_height(), img.get_format()])
		img.save_png(OUT + f.get_basename() + ".png")
		var w: PackedByteArray = d.slice(w_off)
		@warning_ignore("integer_division")
		print("F   width bytes=%d pairs=%d" % [w.size(), w.size() / 2])
		var line := ""
		@warning_ignore("integer_division")
		for i in mini(96, w.size() / 2):
			var l: int = MF._s8(w[i * 2])
			var r: int = MF._s8(w[i * 2 + 1])
			line += "%d:%d/%d " % [i, l, r]
			if (i + 1) % 12 == 0:
				print("F   " + line)
				line = ""
		if line != "":
			print("F   " + line)
	print("F done")
	quit()
