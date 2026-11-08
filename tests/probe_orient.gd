extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

func _initialize() -> void:
	_go()

func _walk(n: Node, rows: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi := n as MeshInstance3D
		for si in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if v.size() == 0:
				continue
			var aabb := AABB(v[0], Vector3.ZERO)
			for p in v:
				aabb = aabb.expand(p)
			var s := aabb.size
			var thin := "Y"
			if s.x <= s.y and s.x <= s.z:
				thin = "X"
			elif s.z <= s.y and s.z <= s.x:
				thin = "Z"
			rows.append({"name": String(mi.name), "d": max(s.x, max(s.y, s.z)),
				"s": s, "thin": thin, "surf": si})
	for c in n.get_children():
		_walk(c, rows)

func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	var holder: Node3D = res["root"]
	world.add_child(holder)
	for i in 2:
		await process_frame
	var rows: Array = []
	_walk(holder, rows)
	rows.sort_custom(func(a, b): return float(a["d"]) > float(b["d"]))
	var vert := 0
	for r in rows:
		if String(r["thin"]) != "Y":
			vert += 1
	for r in rows.slice(0, 18):
		var s: Vector3 = r["s"]
		print("OR %s s%d size=(%.1f,%.1f,%.1f) thin=%s" % [r["name"], int(r["surf"]), s.x, s.y, s.z, r["thin"]])
	print("SUM surf=%d vertical=%d horizontal=%d" % [rows.size(), vert, rows.size() - vert])
	print("DONE")
	quit()
