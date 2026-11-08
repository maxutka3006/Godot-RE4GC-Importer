extends SceneTree
## Texture and flags of the two parts of the event head.

const MB := preload("res://re4/MeshBuilder.gd")
const Parser := preload("res://re4/RE4BinaryParser.gd")
const TP := preload("res://re4/TplTexture.gd")


func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var ev: Dictionary = Parser.parse_event(d)
	var bins := {}
	for it in ev.items:
		bins[String(it.label)] = it.data
	var m: Dictionary = MB.parse(bins["event/model/ev0000/ev0001.bin"])
	for pi in (m["parts"] as Array).size():
		var p: Dictionary = m["parts"][pi]
		print("p%d tex_id=%d flags=0x%02x n_tex=%d" % [pi, int(p.tex_id), int(p.flags),
			int(m.n_tex)])
	var pal: Array = TP.palette_textures(bins["event/model/ev0000/ev0001.tpl"])
	print("tex palette=%d" % pal.size())
	for i in pal.size():
		var t: Texture2D = pal[i]
		var im: Image = t.get_image()
		print("tex %d %dx%d fmt=%s alpha=%s" % [i, im.get_width(), im.get_height(),
			im.get_format(), str(im.detect_alpha() != Image.ALPHA_NONE)])
	quit(0)
