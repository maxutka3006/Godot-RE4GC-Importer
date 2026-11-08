extends SceneTree
## Finds every TPL inside slot 0x1D by its magic and decodes it: the block carries the whole
## cockpit/HUD texture set for the 64 ids of its id table.
const P = preload("res://re4/RE4BinaryParser.gd")
const TP := preload("res://re4/TplTexture.gd")
const A := "/home/user/workspace/re4data/etc/core.das"
const OUT := "/home/user/workspace/frames/cockpit/"


func _u32(d: PackedByteArray, p: int) -> int:
	if p < 0 or p + 4 > d.size():
		return -1
	return (d[p] << 24) | (d[p + 1] << 16) | (d[p + 2] << 8) | d[p + 3]


func _initialize() -> void:
	var c: Dictionary = P.open_container(A)
	var d: PackedByteArray = (c["entries"][25] as Dictionary).data
	var hits: Array = []
	var p := 0
	while p + 4 < d.size():
		if _u32(d, p) == 0x0020AF30:
			hits.append(p)
			p += 4
		else:
			p += 4
	print("M tpl_magic_hits=%d" % hits.size())
	var shown: Array = []
	for i in mini(hits.size(), 12):
		shown.append("0x%X" % int(hits[i]))
	print("M first=%s" % ", ".join(shown))
	var total := 0
	var imgs := 0
	for i in hits.size():
		var off: int = int(hits[i])
		var texs: Array = TP.palette_textures(d.slice(off))
		total += 1
		for j in texs.size():
			var img: Image = (texs[j] as Texture2D).get_image()
			img.save_png("%st%02d_%02d.png" % [OUT, i, j])
			imgs += 1
			print("  tpl[%d] off=0x%X img=%d %dx%d" % [i, off, j, img.get_width(), img.get_height()])
	print("M tpls=%d images=%d" % [total, imgs])
	print("M done")
