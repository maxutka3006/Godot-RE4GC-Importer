extends SceneTree
## The 5 textures of the head palette (pl00.drs entry 3), saved so they can be looked at.

const EXT := preload("res://re4/ExternalBins.gd")
const TP := preload("res://re4/TplTexture.gd")


func _initialize() -> void:
	var ext = EXT.new("res://../re4data/Evd")
	var ents: Array = ext.archive("em/pl00.drs")
	var d: PackedByteArray = ents[3].data
	var texs: Array = TP.palette_textures(d)
	print("palette n=%d" % texs.size())
	for t in texs.size():
		var img: Image = (texs[t] as Texture2D).get_image()
		var a := img.detect_alpha()
		print("tex %d %dx%d alpha=%d fmt_img=%d" % [t, img.get_width(), img.get_height(), a, img.get_format()])
		img.save_png("res://../frames/head_t%d.png" % t)
	print("done")
