extends SceneTree
## The chain probe printed (0,0,0) for every work: global_transform only composes inside the
## tree, and the previous run read it on a detached root. This adds the root, waits two frames
## for the transform cache, then keys groups by mesh RID (not by the size string, which merges
## different meshes) and prints where the repeated geometry actually stands.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": false})
	if not res.get("ok", false):
		print("B fail ", str(res.get("error", "")))
		quit()
		return
	var root: Node3D = res.root
	get_root().add_child(root)
	await process_frame
	await process_frame
	var groups: Dictionary = {}
	var n := 0
	var stack: Array = [root]
	while not stack.is_empty():
		var nd: Node = stack.pop_back()
		for c in nd.get_children():
			stack.append(c)
		if nd is MeshInstance3D and (nd as MeshInstance3D).mesh != null:
			n += 1
			var rid: int = (nd as MeshInstance3D).mesh.get_rid().get_id()
			if not groups.has(rid):
				groups[rid] = []
			(groups[rid] as Array).append(nd)
	print("C instances=%d meshes=%d" % [n, groups.size()])
	var rows: Array = []
	for k in groups:
		var arr: Array = groups[k]
		var box: AABB = (arr[0] as MeshInstance3D).mesh.get_aabb()
		rows.append({"n": arr.size(), "sz": box.size, "arr": arr})
	rows.sort_custom(func(a, b): return int(a["n"]) > int(b["n"]))
	for i in mini(6, rows.size()):
		var r: Dictionary = rows[i]
		var sz: Vector3 = r["sz"]
		print("U n=%d size=(%.1f, %.1f, %.1f)" % [int(r["n"]), sz.x, sz.y, sz.z])
		var arr2: Array = r["arr"]
		for j in mini(8, arr2.size()):
			var mi: MeshInstance3D = arr2[j]
			var p: Vector3 = mi.global_transform.origin
			var e: Vector3 = mi.global_transform.basis.get_euler()
			print("P   %s pos=(%.2f, %.2f, %.2f) rot=(%.1f, %.1f, %.1f)" % [mi.name, p.x, p.y, p.z, rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z)])
	print("B done")
	quit()
