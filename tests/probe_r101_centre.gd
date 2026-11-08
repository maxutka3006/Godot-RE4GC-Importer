extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	var holder: Node3D = res["root"]
	root.add_child(holder)
	for i in 3:
		await process_frame
	var acc: Array = []
	_walk(holder, acc)
	var hit := 0
	for r in acc:
		var b: AABB = r["box"]
		if b.position.x <= 0.0 and b.end.x >= 0.0 and b.position.z <= 0.0 and b.end.z >= 0.0:
			hit += 1
			if hit <= 8:
				print("AT0 %s size=(%.1f,%.1f,%.1f) y=(%.1f..%.1f) surf=%d tex=%d" % [r["name"],
						b.size.x, b.size.y, b.size.z, b.position.y, b.end.y, r["surf"], r["tex"]])
	print("AT0 total=%d" % hit)
	# what covers the widest ground area right at the centre
	acc.sort_custom(func(a, b): return a["box"].size.x * a["box"].size.z > b["box"].size.x * b["box"].size.z)
	print("FLAT lowest y=%.1f highest y=%.1f" % [_miny(acc), _maxy(acc)])
	quit()

func _miny(acc: Array) -> float:
	var v := 1e9
	for r in acc:
		v = minf(v, (r["box"] as AABB).position.y)
	return v

func _maxy(acc: Array) -> float:
	var v := -1e9
	for r in acc:
		v = maxf(v, (r["box"] as AABB).end.y)
	return v

func _walk(n: Node, acc: Array) -> void:
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n
		if mi.mesh != null:
			var s: int = mi.mesh.get_surface_count()
			var t: int = 0
			for k in s:
				var m: Material = mi.mesh.surface_get_material(k)
				if m is BaseMaterial3D and (m as BaseMaterial3D).albedo_texture != null:
					t += 1
			acc.append({"name": String(mi.name), "box": mi.global_transform * mi.mesh.get_aabb(),
					"surf": s, "tex": t})
	for ch in n.get_children():
		_walk(ch, acc)
