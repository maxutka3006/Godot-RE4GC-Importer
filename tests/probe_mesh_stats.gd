extends SceneTree
## "Black spaghetti" means the triangles themselves are wrong: a strip or a quad turned into a
## triangle list with the wrong order connects unrelated vertices and makes long thin slivers.
## This measures every unique room mesh: its AABB, the average and the longest triangle edge, and
## how many triangles are degenerate. A mesh whose longest edge dwarfs its own box has a broken
## index buffer, not a broken placement.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const DAS := "res://../re4data/St1/r100.das"


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": false})
	var seen := {}
	var rows: Array = []
	_walk(res["root"], seen, rows)
	rows.sort_custom(func(a, b): return float(a["maxedge"]) > float(b["maxedge"]))
	print("MESHES unique=%d" % rows.size())
	for r in rows.slice(0, 14):
		print("M %-10s tris=%-6d box=(%.1f,%.1f,%.1f) avg=%.2f max=%.1f deg=%d" % [
				r["name"], r["tris"], r["box"].x, r["box"].y, r["box"].z,
				r["avgedge"], r["maxedge"], r["deg"]])
	quit()


func _walk(n: Node, seen: Dictionary, rows: Array) -> void:
	if n is MeshInstance3D and n.mesh != null:
		var key: int = (n.mesh as Mesh).get_instance_id()
		if not seen.has(key):
			seen[key] = true
			rows.append(_measure(n.mesh, String(n.name)))
	for c in n.get_children():
		_walk(c, seen, rows)


func _measure(mesh: Mesh, nm: String) -> Dictionary:
	var tris := 0
	var deg := 0
	var total := 0.0
	var longest := 0.0
	var box := AABB()
	var first := true
	for s in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx = arr[Mesh.ARRAY_INDEX]
		if v.is_empty():
			continue
		for p in v:
			if first:
				box = AABB(p, Vector3.ZERO)
				first = false
			else:
				box = box.expand(p)
		if idx == null:
			continue
		@warning_ignore("integer_division")
		var n: int = (idx as PackedInt32Array).size() / 3
		for t in n:
			var a: Vector3 = v[idx[t * 3]]
			var b: Vector3 = v[idx[t * 3 + 1]]
			var c: Vector3 = v[idx[t * 3 + 2]]
			tris += 1
			var e: float = maxf(maxf(a.distance_to(b), b.distance_to(c)), c.distance_to(a))
			total += e
			longest = maxf(longest, e)
			if (b - a).cross(c - a).length() * 0.5 < 1e-9:
				deg += 1
	return {"name": nm, "tris": tris, "box": box.size, "avgedge": total / maxf(1.0, float(tris)),
			"maxedge": longest, "deg": deg}
