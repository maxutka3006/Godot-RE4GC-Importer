extends SceneTree
## Dumps the texture the black hills use and reports its channel statistics. Three works with a
## 128x128 image of mean brightness 0.083 cover the whole slope, so the picture decides whether
## that is a real dark diffuse map or the flat filler slot of the palette.

const RS = preload("res://re4/Re4Stage.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var stage: Dictionary = RS.SL.load_stage(PATH, {})
	var r: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
		"room_works": false, "max_blocks": 0})
	var root: Node = r["root"]
	var saved := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var node := mi as MeshInstance3D
		if not str(node.name).begins_with("w00"):
			continue
		var m: Mesh = node.mesh
		if m == null:
			continue
		for si in m.get_surface_count():
			var mat := node.get_surface_override_material(si)
			if mat == null or not (mat is BaseMaterial3D):
				continue
			var img: Image = (mat as BaseMaterial3D).albedo_texture.get_image() \
				if (mat as BaseMaterial3D).albedo_texture != null else null
			if img == null:
				continue
			var w := img.get_width()
			var h := img.get_height()
			if w != 128 or h != 128:
				continue
			var sr := 0.0
			var sa := 0.0
			var n := 0
			for y in h:
				for x in w:
					var c := img.get_pixel(x, y)
					sr += maxf(c.r, maxf(c.g, c.b))
					sa += c.a
					n += 1
			print("Y %s surf=%d %dx%d rgb=%.3f alpha=%.3f" % [str(node.name), si, w, h,
				sr / float(n), sa / float(n)])
			if saved < 1:
				img.save_png("/home/user/workspace/tex128.png")
				saved += 1
	print("Y done saved=%d" % saved)
	quit()
