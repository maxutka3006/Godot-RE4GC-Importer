extends SceneTree
## What core.das carries: the tag histogram and every texture of it, so the leftovers of the
## Dolphin dump (HUD, fonts, item icons) can be matched against it.

const P = preload("res://re4/RE4BinaryParser.gd")
const TP = preload("res://re4/TplTexture.gd")
const OUT := "/home/user/workspace/frames/corepal/"


func _initialize() -> void:
	var c: Dictionary = P.open_container("/home/user/workspace/re4data/etc/core.das")
	if not c.get("ok", false):
		print("X fail %s" % c.get("error", ""))
		quit()
		return
	var hist: Dictionary = {}
	for e in c.entries:
		hist[e.tag] = int(hist.get(e.tag, 0)) + 1
	print("X entries=%d tags=%s" % [c.entries.size(), str(hist)])
	var n_tex := 0
	var n_img := 0
	for e in c.entries:
		if e.tag != "TPL":
			continue
		var texs: Array = TP.palette_textures(e.data)
		if texs.is_empty():
			continue
		n_tex += 1
		for k in texs.size():
			var t = texs[k]
			if t == null:
				continue
			var img: Image = t.get_image()
			if img == null:
				continue
			img.save_png("%se%03d_%02d_%dx%d.png" % [OUT, int(e.index), k, img.get_width(), img.get_height()])
			n_img += 1
	print("X tpl=%d images=%d" % [n_tex, n_img])
	quit()
