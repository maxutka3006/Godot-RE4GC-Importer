extends SceneTree
## The textures of core.das: TPL entries decoded, the TEX entry saved raw so the id texture
## data block (HUD, fonts) can be read the same way title.dat's is.

const P = preload("res://re4/RE4BinaryParser.gd")
const TP = preload("res://re4/TplTexture.gd")
const OUT := "/home/user/workspace/frames/corepal/"


func _initialize() -> void:
	var c: Dictionary = P.open_container("/home/user/workspace/re4data/etc/core.das")
	if not c.get("ok", false):
		print("X fail %s" % c.get("error", ""))
		quit()
		return
	var n_tex := 0
	var n_img := 0
	for e in c.entries:
		if e.tag == "TEX":
			var f := FileAccess.open("/home/user/workspace/core_tex.bin", FileAccess.WRITE)
			f.store_buffer(e.data)
			f.close()
			print("X tex entry=%d bytes=%d head=%08X" % [int(e.index), e.data.size(), e.data.slice(0, 4).decode_u32(0)])
			continue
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
