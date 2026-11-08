extends SceneTree
## r100: (a) true duplicates = same mesh RID, origins within 1 m, yaw within 10 deg;
## (b) every texture name reachable from placed surfaces, so the ground slot can be picked
## from data instead of guessed.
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
				var owner_name: String = str(a.get_parent().name)
				per_node[owner_name] = int(per_node.get(owner_name, 0)) + 1
				if shown < 10:
					shown += 1
					print("D dup rid=%d d=%.3f a=(%.1f,%.1f,%.1f) b=(%.1f,%.1f,%.1f) node=%s" % [rid, d, pa.x, pa.y, pa.z, pb.x, pb.y, pb.z, owner_name])
	print("D dup_pairs=%d" % dups)
	for k in per_node.keys():
		print("D dup_node %s = %d" % [str(k), int(per_node[k])])

	var texs: Dictionary = {}
	for mi in list:
		var sc: int = mi.mesh.get_surface_count()
		for i in range(sc):
			var mm: Material = mi.get_surface_override_material(i)
			if mm == null:
				mm = mi.mesh.surface_get_material(i)
			if mm is StandardMaterial3D:
				var t: Texture2D = (mm as StandardMaterial3D).albedo_texture
				if t != null:
					var nm: String = t.resource_path.get_file()
					texs[nm] = int(texs.get(nm, 0)) + 1
	var keys: Array = texs.keys()
	keys.sort_custom(func(x, y): return int(texs[x]) > int(texs[y]))
	print("D tex_unique=%d" % keys.size())
	for i in range(min(24, keys.size())):
		print("D tex %s n=%d" % [str(keys[i]), int(texs[keys[i]])])
	for k in keys:
		var low: String = str(k).to_lower()
		if low.contains("ground") or low.contains("soil") or low.contains("dirt") or low.contains("road") or low.contains("earth"):
			print("D texhit %s n=%d" % [str(k), int(texs[k])])
	quit()
