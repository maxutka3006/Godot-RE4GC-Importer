extends SceneTree
## World AABBs of every mesh in area 0, grouped by triangle count. A group with many members is
## either a repeated prop laid out along the road or the same geometry stacked in one spot, and only
## the world centres tell which. The tree must be in the SceneTree or global_transform stays stale.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"block_area": 0})
	if not bool(r.get("ok", false)):
		print("W build failed")
		quit()
		return
	var root: Node3D = r["root"]
	get_root().add_child(root)
	await process_frame
	var groups := {}
	var total := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		if mesh == null or mesh.get_surface_count() == 0:
			continue
		total += 1
		var arr: Array = mesh.surface_get_arrays(0)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		@warning_ignore("integer_division")
		var tris: int = idx.size() / 3 if idx.size() > 0 else 0
		var box: AABB = mi.global_transform * mesh.get_aabb()
		var c: Vector3 = box.get_center() * 0.001
		var sz: Vector3 = box.size * 0.001
		if not groups.has(tris):
			groups[tris] = []
		(groups[tris] as Array).append([mi.name, c, sz])
	print("W meshes=%d groups=%d" % [total, groups.size()])
	var keys: Array = groups.keys()
	keys.sort()
	keys.reverse()
	for k in keys:
		var list: Array = groups[k]
		if list.size() < 3:
			continue
		print("W == tris=%d n=%d" % [k, list.size()])
		for it in list:
			var c: Vector3 = it[1]
			var sz: Vector3 = it[2]
			print("W   %-10s c=(%7.2f,%7.2f,%7.2f) size=(%6.2f,%5.2f,%6.2f)" % [it[0], c.x, c.y, c.z, sz.x, sz.y, sz.z])
	print("W done")
	quit()
