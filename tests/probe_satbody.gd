extends SceneTree
## SAT as real physics: the floor and slope triangles become a StaticBody3D with one concave shape,
## so a scene can walk the room instead of only looking at it.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const R101 := "/home/user/workspace/re4data/St1/r101.das"
const R100 := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	for pair in [[R101, "r101"], [R100, "r100"]]:
		var path: String = pair[0]
		var tag: String = pair[1]
		var st: Dictionary = SL.load_stage(path)
		if not st.get("ok", false):
			print("C %s load_fail %s" % [tag, str(st.get("error", ""))])
			continue
		for mode in ["collision_only", "both"]:
			var opts: Dictionary = {"textures": true, "block_area": 1}
			if mode == "collision_only":
				opts["sat_collision"] = true
			else:
				opts["sat_ground"] = true
				opts["sat_collision"] = true
			var res: Dictionary = RS.build(st, opts)
			if not res.get("ok", false):
				print("C %s %s build_fail %s" % [tag, mode, str(res.get("error", ""))])
				continue
			var root: Node3D = res["root"]
			var stats: Dictionary = res["stats"]
			var bodies: Array = []
			var grounds: Array = []
			_walk(root, bodies, grounds)
			print("C %s %s meshes=%d bodies=%d grounds=%d faces=%d err=%d" % [
				tag, mode, int(stats.get("meshes", 0)), bodies.size(), grounds.size(),
				int(stats.get("sat_collision_faces", 0)), (stats.get("errors", []) as Array).size()])
			for b in bodies:
				var body: StaticBody3D = b
				var cs: CollisionShape3D = null
				for ch in body.get_children():
					if ch is CollisionShape3D:
						cs = ch
						break
				if cs == null or cs.shape == null:
					print("C %s body %s no_shape" % [tag, body.name])
					continue
				var shape: ConcavePolygonShape3D = cs.shape
				var f: PackedVector3Array = shape.get_faces()
				var box: AABB = _faces_box(f)
				@warning_ignore("integer_division")
				print("C %s body=%s shape=%s faces=%d box_pos=%s box_size=%s" % [
					tag, body.name, shape.get_class(), f.size() / 3,
					_v(box.position), _v(box.size)])
			for g in grounds:
				var mi: MeshInstance3D = g
				print("C %s ground=%s aabb=%s" % [tag, mi.name, _v(mi.mesh.get_aabb().size)])
			root.free()
	print("C done")


func _walk(n: Node, bodies: Array, grounds: Array) -> void:
	if n is StaticBody3D:
		bodies.append(n)
	if n is MeshInstance3D and n.has_meta("sat_ground"):
		grounds.append(n)
	for ch in n.get_children():
		_walk(ch, bodies, grounds)


func _faces_box(f: PackedVector3Array) -> AABB:
	if f.is_empty():
		return AABB()
	var box := AABB(f[0], Vector3.ZERO)
	for p in f:
		box = box.expand(p)
	return box


func _v(v: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [v.x, v.y, v.z]
