extends SceneTree
## Dumps every texture of the r100 room palette as PNG so the ground slot can be picked by eye.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/pal100/"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var st: Dictionary = SL.load_stage(PATH)
	var stats: Dictionary = {}
	var pal: Array = RS._room_textures(st, stats)
	print("P palette=%d" % pal.size())
	for i in range(pal.size()):
		var t: Texture2D = pal[i] as Texture2D
		if t == null:
			print("P %d null" % i)
			continue
		var img: Image = t.get_image()
		if img == null:
			print("P %d no_image" % i)
			continue
		var path: String = OUT + "pal_%02d.png" % i
		img.save_png(path)
		print("P %d %dx%d %s" % [i, img.get_width(), img.get_height(), img.get_format()])
	quit()
