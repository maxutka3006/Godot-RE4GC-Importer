extends SceneTree
## Part 1: dump the ETM / ETS / ITM payloads of r101.das.
## Part 2: rasterise the SAT floor and the visible meshes into 1 m cells and report the coverage.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	var stage: Dictionary = SL.load_stage(PATH)
	_dump(stage)
	_coverage(stage)
	quit()


func _dump(stage: Dictionary) -> void:
	print("D stage keys=", stage.keys())
	var ents: Array = stage.get("entries", [])
	if ents.is_empty():
		ents = stage.get("items", [])
	print("D entries=", ents.size())
	if ents.size() > 0:
		print("D first entry keys=", (ents[0] as Dictionary).keys())
	for it in ents:
		var tag := String(it.get("tag", ""))
		if tag != "ETM" and tag != "ETS" and tag != "ITM":
			continue
		var d: PackedByteArray = it.get("data", PackedByteArray())
		print("D ", tag, " size=", d.size(), " off=", it.get("offset", -1),
				" hex=", d.slice(0, 96).hex_encode())


func _coverage(stage: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	var res: Dictionary = RS.build(stage, {})
	print("G build ok=", res.get("ok"), " err=", res.get("error", ""),
			" ms=", Time.get_ticks_msec() - t0)
	var vis := {}
	var vroot: Node3D = res.get("root")
	if vroot != null:
		_collect(vroot, vis, 0.5)
	var sroot := Node3D.new()
	var sstats := {}
	RS._sat_collision(stage, sroot, sstats)
	var sat := {}
	_collect(sroot, sat, 0.9)
	var hit := 0
	for k in sat.keys():
		if vis.has(k):
			hit += 1
	print("G sat_cells=", sat.size(), " vis_cells=", vis.size(), " covered=", hit,
			" pct=%.1f" % (100.0 * float(hit) / maxf(1.0, float(sat.size()))))


func _collect(n: Node, grid: Dictionary, min_ny: float) -> void:
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				_rast(mi.mesh.surface_get_arrays(s), mi, grid, min_ny)
	for ch in n.get_children():
		_collect(ch, grid, min_ny)


func _rast(arrays: Array, mi: MeshInstance3D, grid: Dictionary, min_ny: float) -> void:
	var raw_v = arrays[Mesh.ARRAY_VERTEX]
	if raw_v == null:
		return
	var verts: PackedVector3Array = raw_v
	var raw_i = arrays[Mesh.ARRAY_INDEX]
	var idx := PackedInt32Array()
	if raw_i != null:
		idx = raw_i
	var xf := mi.global_transform
	@warning_ignore("integer_division")
	var n: int = idx.size() / 3 if idx.size() > 0 else verts.size() / 3
	for t in n:
		var a: Vector3
		var b: Vector3
		var c: Vector3
		if idx.size() > 0:
			a = xf * verts[idx[t * 3]]
			b = xf * verts[idx[t * 3 + 1]]
			c = xf * verts[idx[t * 3 + 2]]
		else:
			a = xf * verts[t * 3]
			b = xf * verts[t * 3 + 1]
			c = xf * verts[t * 3 + 2]
		var nrm: Vector3 = (b - a).cross(c - a)
		if nrm.length_squared() < 1e-12:
			continue
		if absf(nrm.normalized().y) < min_ny:
			continue
		var x0: int = int(floor(minf(a.x, minf(b.x, c.x))))
		var x1: int = int(floor(maxf(a.x, maxf(b.x, c.x))))
		var z0: int = int(floor(minf(a.z, minf(b.z, c.z))))
		var z1: int = int(floor(maxf(a.z, maxf(b.z, c.z))))
		for cx in range(x0, x1 + 1):
			for cz in range(z0, z1 + 1):
				if _in_tri(Vector2(cx + 0.5, cz + 0.5), Vector2(a.x, a.z),
						Vector2(b.x, b.z), Vector2(c.x, c.z)):
					grid[Vector2i(cx, cz)] = true


static func _in_tri(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d1: float = (p.x - b.x) * (a.y - b.y) - (a.x - b.x) * (p.y - b.y)
	var d2: float = (p.x - c.x) * (b.y - c.y) - (b.x - c.x) * (p.y - c.y)
	var d3: float = (p.x - a.x) * (c.y - a.y) - (c.x - a.x) * (p.y - a.y)
	var neg: bool = d1 < 0.0 or d2 < 0.0 or d3 < 0.0
	var pos: bool = d1 > 0.0 or d2 > 0.0 or d3 > 0.0
	return not (neg and pos)
