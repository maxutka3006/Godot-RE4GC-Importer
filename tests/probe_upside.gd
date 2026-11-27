extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"

func _initialize() -> void:
	_go()

func _go() -> void:
	var st: Dictionary = SL.load_stage(DAS)
	if not st.get("ok", false):
		print("U load fail")
		quit()
		return
	var res: Dictionary = RS.build(st, {"textures": false, "empty_grey": false})
	var room: Node3D = res.root
	root.add_child(room)
	var up := 0.0
	var down := 0.0
	var up_t := 0
	var down_t := 0
	var per_up := {}
	var per_down := {}
	var n := 0
	for mi in _all(room):
		var xf: Transform3D = _wx(mi)
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		var nm := (mi as MeshInstance3D).name
		for si in mesh.get_surface_count():
			var arr: Array = mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			if v.is_empty():
				continue
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var order: PackedInt32Array
			if idx.is_empty():
				order = PackedInt32Array()
				order.resize(v.size())
				for i in v.size():
					order[i] = i
			else:
				order = idx
			@warning_ignore("integer_division")
			for t in order.size() / 3:
				var i0 := order[t * 3]
				var i1 := order[t * 3 + 1]
				var i2 := order[t * 3 + 2]
				if i0 >= v.size() or i1 >= v.size() or i2 >= v.size():
					continue
				var a: Vector3 = xf * v[i0]
				var b: Vector3 = xf * v[i1]
				var c: Vector3 = xf * v[i2]
				var nn := Vector3.ZERO
				if nr.size() == v.size():
					nn = (xf.basis * nr[i0]).normalized()
				else:
					nn = (b - a).cross(c - a).normalized()
				if absf(nn.y) <= 0.6:
					continue
				var ar := absf((b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)) * 0.5
				n += 1
				if nn.y > 0.0:
					up += ar
					up_t += 1
					per_up[nm] = float(per_up.get(nm, 0.0)) + ar
				else:
					down += ar
					down_t += 1
					per_down[nm] = float(per_down.get(nm, 0.0)) + ar
	print("U flat tris=", n, " up_m2=%.1f" % up, " down_m2=%.1f" % down,
		" up_tris=", up_t, " down_tris=", down_t)
	var keys: Array = per_down.keys()
	keys.sort_custom(func(p, q): return float(per_down[p]) > float(per_down[q]))
	print("U works_down=", keys.size(), " works_up=", per_up.size())
	for i in min(keys.size(), 15):
		print("UPDOWN %s down_m2=%.2f up_m2=%.2f" % [keys[i], float(per_down[keys[i]]), float(per_up.get(keys[i], 0.0))])
	print("DONE")
	quit()

func _all(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append(n)
	for c in n.get_children():
		out.append_array(_all(c))
	return out

func _wx(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t
