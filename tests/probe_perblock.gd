extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

func _world_aabb(mi: MeshInstance3D) -> AABB:
	var gt := mi.global_transform
	var b := AABB()
	var first := true
	for si in mi.mesh.get_surface_count():
		var arr: Array = mi.mesh.surface_get_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for p in v:
			var w: Vector3 = gt * p
			if first:
				b = AABB(w, Vector3.ZERO)
				first = false
			else:
				b = b.expand(w)
	return b

func _walk(n: Node, rows: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi := n as MeshInstance3D
		var b := _world_aabb(mi)
		var tris := 0
		for si in mi.mesh.get_surface_count():
			tris += mi.mesh.surface_get_array_len(si)
		rows.append({"name": String(mi.name), "blk": String(n.get_parent().name),
			"size": b.size, "c": b.get_center(), "d": max(b.size.x, max(b.size.y, b.size.z)), "tris": tris})
	for c in n.get_children():
		_walk(c, rows)

func _initialize() -> void:
	_go()

func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": false})
	var holder: Node3D = res["root"]
	world.add_child(holder)
	for i in 3:
		await process_frame
	var rows: Array = []
	_walk(holder, rows)
	var per := {}
	for r in rows:
		var k: String = r["blk"]
		if not per.has(k):
			per[k] = {"n": 0, "tris": 0, "bb": AABB(), "first": true}
		var e: Dictionary = per[k]
		e["n"] = int(e["n"]) + 1
		e["tris"] = int(e["tris"]) + int(r["tris"])
		var bb: AABB = AABB(r["c"] - (r["size"] as Vector3) * 0.5, r["size"])
		if bool(e["first"]):
			e["bb"] = bb
			e["first"] = false
		else:
			e["bb"] = (e["bb"] as AABB).merge(bb)
	var keys: Array = per.keys()
	keys.sort()
	for k in keys:
		var e: Dictionary = per[k]
		var b: AABB = e["bb"]
		print("PB %s meshes=%d tris=%d aabb=(%.1f,%.1f,%.1f)..(%.1f,%.1f,%.1f)" % [k, e["n"], e["tris"],
			b.position.x, b.position.y, b.position.z, b.end.x, b.end.y, b.end.z])
	rows.sort_custom(func(a, b): return float(a["d"]) > float(b["d"]))
	for r in rows.slice(0, 14):
		var s: Vector3 = r["size"]
		var c: Vector3 = r["c"]
		print("BIG %s %s size=(%.1f,%.1f,%.1f) c=(%.1f,%.1f,%.1f)" % [r["blk"], r["name"], s.x, s.y, s.z, c.x, c.y, c.z])
	var f := FileAccess.open("/home/user/workspace/frames/blocks.csv", FileAccess.WRITE)
	f.store_line("blk,name,cx,cz,sx,sz,y0,y1")
	for r in rows:
		var c: Vector3 = r["c"]
		var sz: Vector3 = r["size"]
		f.store_line("%s,%s,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f" % [r["blk"], r["name"], c.x, c.z, sz.x, sz.z, c.y - sz.y * 0.5, c.y + sz.y * 0.5])
	f.close()
	print("CSV written")
	print("DONE")
	quit()
