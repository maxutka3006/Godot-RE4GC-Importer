extends SceneTree
## Which meshes are huge, and which one encloses the start point? The black sheet over the whole
## frame has to be either a very large mesh or a mesh whose box holds the camera. AABB values come
## out in the render space, where the room's 240 m read as 0.24, so everything is scaled to metres.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const START := Vector3(-99.685, 1.2, -1.343)


func _initialize() -> void:
	await _run()


func _tris(mesh: Mesh) -> int:
	var n := 0
	for i in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(i)
		var idx = arr[Mesh.ARRAY_INDEX]
		if idx != null:
			n += int(idx.size() / 3)
	return n


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"block_area_pos": START, "dedupe_overlap": -1})
	if not bool(r.get("ok", false)):
		print("X build failed")
		return
	var root: Node3D = r["root"]
	get_root().add_child(root)
	await process_frame
	var p: Vector3 = START * 0.001
	var rows: Array = []
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		var box: AABB = mi.global_transform * mesh.get_aabb()
		var s: Vector3 = box.size
		var c: Vector3 = box.get_center()
		var span: float = maxf(s.x, maxf(s.y, s.z))
		var big: bool = span > 0.05
		var holds: bool = box.has_point(p)
		if not (big or holds):
			continue
		var who: String = "%s/%s" % [str(mi.get_parent().name), str(mi.name)]
		rows.append([span, "%s c=(%.1f,%.1f,%.1f) size=(%.1f,%.1f,%.1f) tris=%d big=%s holds=%s" % [
			who, c.x * 1000.0, c.y * 1000.0, c.z * 1000.0,
			s.x * 1000.0, s.y * 1000.0, s.z * 1000.0, _tris(mesh), str(big), str(holds)]])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	print("X rows=%d of %d" % [rows.size(), root.find_children("*", "MeshInstance3D", true, false).size()])
	for i in range(mini(25, rows.size())):
		print("X ", rows[i][1])
	print("X done")
	quit()
