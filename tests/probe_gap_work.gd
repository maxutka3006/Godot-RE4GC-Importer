extends SceneTree
## Which SMD work should cover the spot the game puts Leon on in r101, and what the builder
## actually made of it. Prints the work records near (-9.7, 1.963) and every mesh whose box
## overlaps the gap west of the solid block, so the two lists can be paired by name.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"
const CX := -9.7
const CZ := 1.963


func _initialize() -> void:
	await _run()
	quit()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var works: Array = []
	for it in st.get("entries", []):
		if String(it.get("tag", "")) == "SMD":
			var c: Dictionary = SL.parse_csmd(it["data"])
			works = c.get("works", [])
			print("C smd works=%d n_bin=%d n_tpl=%d" % [works.size(), int(c.get("n_bin", 0)), int(c.get("n_tpl", 0))])
	if works.size() > 0:
		print("C keys=%s" % str((works[0] as Dictionary).keys()))
		print("C first=%s" % str(works[0]))
	var res: Dictionary = RS.build(st, {"textures": false, "etc_models": false, "script_models": false})
	var stats: Dictionary = res["stats"]
	print("C placed=%d meshes=%d tris=%d errors=%d" % [int(stats.get("placed", 0)), int(stats.get("meshes", 0)), int(stats.get("triangles", 0)), (stats.get("errors", []) as Array).size()])
	var root: Node3D = res["root"]
	var by_name := {}
	if root != null:
		_walk(root, by_name)
	print("C nodes=%d" % by_name.size())
	for w in works:
		var d: Dictionary = w
		var p := Vector3.ZERO
		if d.has("pos"):
			var v: Variant = d["pos"]
			if typeof(v) == TYPE_VECTOR3:
				p = v
			elif typeof(v) == TYPE_ARRAY:
				var a: Array = v
				if a.size() >= 3:
					p = Vector3(float(a[0]), float(a[1]), float(a[2]))
		if p.length() > 2000.0:
			p = p * 0.001
		var dx: float = p.x - CX
		var dz: float = p.z - CZ
		if sqrt(dx * dx + dz * dz) <= 12.0:
			var nm := "w%03d" % int(d.get("work_no", -1))
			var made: bool = by_name.has(nm)
			print("W no=%s bin=%s pos=(%.2f, %.2f, %.2f) node=%s tris=%d" % [str(d.get("work_no")), str(d.get("bin")), p.x, p.y, p.z, nm if made else "-", int(by_name.get(nm, 0))])


func _walk(n: Node, out: Dictionary) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var a: AABB = mi.get_aabb()
		var t := 0
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var arr: Array = mi.mesh.surface_get_arrays(s)
				var idx: Variant = arr[Mesh.ARRAY_INDEX]
				if idx != null:
					@warning_ignore("integer_division")
					t += (idx as PackedInt32Array).size() / 3
				else:
					@warning_ignore("integer_division")
					t += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		out[String(n.name)] = t
		var g: Vector3 = mi.global_transform.origin
		var lo: Vector3 = a.position
		var hi: Vector3 = a.position + a.size
		if g.x + hi.x >= -16.0 and g.x + lo.x <= -8.0 and g.z + hi.z >= -4.0 and g.z + lo.z <= 7.0:
			print("M %s pos=(%.2f, %.2f, %.2f) box=(%.1f x %.1f x %.1f) tris=%d" % [n.name, g.x, g.y, g.z, a.size.x, a.size.y, a.size.z, t])
	for c in n.get_children():
		_walk(c, out)
