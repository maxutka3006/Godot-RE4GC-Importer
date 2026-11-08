extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS)
	var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": false})
	if not res.get("ok", false):
		print("P build fail")
		quit()
		return
	var room: Node3D = res.root
	root.add_child(room)
	var found := 0
	for c in room.get_children():
		if not (c is MeshInstance3D):
			continue
		var mi: MeshInstance3D = c
		var a: AABB = mi.transform * mi.get_aabb()
		var area: float = a.size.x * a.size.z
		if a.size.y > 2.0 or area < 60.0:
			continue
		found += 1
		var texs := ""
		for s in mi.mesh.get_surface_count():
			var m = mi.mesh.surface_get_material(s)
			var t: Texture2D = m.get("albedo_texture") if m != null else null
			if t != null and t.get_image() != null:
				texs += " %dx%d" % [t.get_image().get_width(), t.get_image().get_height()]
			else:
				texs += " none"
		print("G %s wsize=(%.1f,%.1f,%.1f) c=(%.1f,%.1f,%.1f) area=%.0f m2 |%s" % [
			mi.name, a.size.x, a.size.y, a.size.z,
			a.position.x + a.size.x * 0.5, a.position.y + a.size.y * 0.5, a.position.z + a.size.z * 0.5,
			area, texs])
	print("TOTAL flat=%d" % found)
	quit()
