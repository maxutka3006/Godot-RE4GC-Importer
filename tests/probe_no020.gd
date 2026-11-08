extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"

func _mean(img: Image) -> float:
	var im: Image = img.duplicate()
	im.resize(16, 16, Image.INTERPOLATE_BILINEAR)
	im.convert(Image.FORMAT_RGBA8)
	var s := 0.0
	for y in 16:
		for x in 16:
			var c := im.get_pixel(x, y)
			s += (c.r + c.g + c.b) / 3.0
	return s / 256.0

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS)
	var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": false})
	if not res.get("ok", false):
		print("P build fail")
		quit()
		return
	var room: Node3D = res.root
	root.add_child(room)
	for nm in ["w016", "w017", "w018", "w019", "w020", "w021"]:
		var mi: MeshInstance3D = room.find_child(nm, true, false)
		if mi == null:
			print("P ", nm, " MISSING")
			continue
		var a: AABB = mi.get_aabb()
		print("P %s size=(%.1f,%.1f,%.1f) c=(%.1f,%.1f,%.1f) surf=%d meta=%s" % [
			nm, a.size.x, a.size.y, a.size.z,
			a.position.x + a.size.x * 0.5, a.position.y + a.size.y * 0.5, a.position.z + a.size.z * 0.5,
			mi.mesh.get_surface_count(), str(mi.get_meta_list())])
		for s in mi.mesh.get_surface_count():
			var m = mi.mesh.surface_get_material(s)
			if m == null:
				print("  S%d no material" % s)
				continue
			var tex: Texture2D = m.get("albedo_texture")
			if tex != null and tex.get_image() != null:
				var im: Image = tex.get_image()
				print("  S%d tex %dx%d mean=%.3f" % [s, im.get_width(), im.get_height(), _mean(im)])
			else:
				print("  S%d no texture albedo=%s" % [s, str(m.get("albedo_color"))])
	print("DONE")
	quit()
