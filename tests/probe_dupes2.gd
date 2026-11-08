extends SceneTree
## r100 duplicates, measured on nodes that are IN the tree (global_position is meaningless
## outside it), plus the room palette so the ground slot can be chosen by index.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _collect(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			out.append(c)
		_collect(c, out)


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": true, "room_works": true})
	if not res.get("ok", false):
		print("D build failed %s" % str(res.get("error", "")))
		quit()
		return
	var root: Node3D = res["root"]
	get_root().add_child(root)
	await process_frame

	var list: Array = []
	_collect(root, list)
	print("D instances=%d" % list.size())

	var by: Dictionary = {}
	for mi in list:
		var rid: int = int(mi.mesh.get_rid().get_id())
		if not by.has(rid):
			by[rid] = []
		(by[rid] as Array).append(mi)

	var dups: int = 0
	var shown: int = 0
	var per_node: Dictionary = {}
	var dup_rids: Dictionary = {}
	for rid in by.keys():
		var arr: Array = by[rid]
		if arr.size() < 2:
			continue
		for i in range(arr.size()):
			for j in range(i + 1, arr.size()):
				var a: MeshInstance3D = arr[i]
				var b: MeshInstance3D = arr[j]
				var pa: Vector3 = a.global_position
				var pb: Vector3 = b.global_position
				var d: float = pa.distance_to(pb)
				if d > 1.0:
					continue
				var fa: Vector3 = -a.global_transform.basis.z
				var fb: Vector3 = -b.global_transform.basis.z
				if rad_to_deg(fa.angle_to(fb)) > 10.0:
					continue
				dups += 1
				dup_rids[rid] = int(dup_rids.get(rid, 0)) + 1
				var nm: String = str(a.get_parent().name)
				per_node[nm] = int(per_node.get(nm, 0)) + 1
				if shown < 12:
					shown += 1
					print("D dup rid=%d d=%.3f a=(%.1f,%.1f,%.1f) node=%s" % [rid, d, pa.x, pa.y, pa.z, nm])
	print("D dup_pairs=%d dup_meshes=%d" % [dups, dup_rids.size()])
	for k in per_node.keys():
		print("D dup_node %s = %d" % [str(k), int(per_node[k])])

	var stats: Dictionary = res["stats"]
	var pal: Array = RS._room_textures(st, stats)
	print("D palette=%d" % pal.size())
	for i in range(pal.size()):
		var t: Texture2D = pal[i] as Texture2D
		if t == null:
			print("D pal %d null" % i)
			continue
		var rn: String = t.resource_name
		var rp: String = t.resource_path.get_file()
		print("D pal %d name=%s path=%s %dx%d" % [i, rn, rp, t.get_width(), t.get_height()])
	quit()
