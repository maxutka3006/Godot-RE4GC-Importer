extends SceneTree
## The "38 copies" figure came from grouping by the AABB size string, which merges different
## meshes that happen to share dimensions. This keys by the mesh RID instead, so a group is one
## resource, and prints where its geometry sits: r100 bakes room coordinates into the vertices,
## so every node transform is identity and only the mesh AABB carries the placement.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": false})
	var root: Node3D = res.root
	get_root().add_child(root)
	var by_mesh := {}
	var identity := 0
	var total := 0
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			total += 1
			if mi.transform.is_equal_approx(Transform3D.IDENTITY):
				identity += 1
			var rid: RID = mi.mesh.get_rid()
			if not by_mesh.has(rid):
				by_mesh[rid] = []
			(by_mesh[rid] as Array).append(mi)
	var keys: Array = []
	for k in by_mesh:
		keys.append(k)
	keys.sort_custom(func(a, b): return (by_mesh[a] as Array).size() > (by_mesh[b] as Array).size())
	print("C instances=%d meshes=%d identity_transforms=%d" % [total, keys.size(), identity])
	for k in keys.slice(0, 3):
		var list: Array = by_mesh[k]
		var first: MeshInstance3D = list[0]
		var ab: AABB = first.mesh.get_aabb()
		print("U n=%d size=(%.1f, %.1f, %.1f) centre=(%.1f, %.1f, %.1f) surfaces=%d" % [
			list.size(), ab.size.x, ab.size.y, ab.size.z, ab.get_center().x, ab.get_center().y,
			ab.get_center().z, first.mesh.get_surface_count()])
		for mi in list.slice(0, 8):
			var m := mi as MeshInstance3D
			print("   %-8s same_mesh=%s aabb_same=%s" % [
				str(m.name), str(m.mesh.get_rid() == first.mesh.get_rid()),
				str(m.mesh.get_aabb().is_equal_approx(ab))])
	print("B done")
