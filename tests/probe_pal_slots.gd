extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var stats := {"errors": []}
	var pal: Array = RS._room_textures(st, stats)
	print("PAL slots=%d errors=%s" % [pal.size(), str(stats["errors"])])
	for i in pal.size():
		var t = pal[i]
		if t == null:
			print("S%d null" % i)
			continue
		var img: Image = (t as Texture2D).get_image()
		var sz: Vector2i = img.get_size()
		@warning_ignore("integer_division")
		var c: Color = img.get_pixel(sz.x / 2, sz.y / 2)
		print("S%d %dx%d c=(%.3f,%.3f,%.3f,%.3f)" % [i, sz.x, sz.y, c.r, c.g, c.b, c.a])
	print("DONE")
