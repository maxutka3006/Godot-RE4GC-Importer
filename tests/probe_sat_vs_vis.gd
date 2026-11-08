extends SceneTree
## Rasterises two floors into one grid: the horizontal triangles of the imported room and the
## floor polygons of the SAT collision (the surface the game walks on). A cell with both is '*',
## import only '#', collision only 'o'. A uniform shift shows up as two parallel bands, a real
## absence as collision-only cells where the import has nothing.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"
const STEP := 2.0
const X0 := -56.0
const Z0 := -44.0
const NX := 52
const NZ := 44


func _key(x: float, z: float) -> Vector2i:
	return Vector2i(int(floor((x - X0) / STEP)), int(floor((z - Z0) / STEP)))


func _collect(node: Node, cells: Dictionary, ymax: float) -> void:
	for mi in _meshes(node):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		var xf: Transform3D = mi.global_transform
		var faces: PackedVector3Array = mesh.get_faces()
		var i := 0
		while i + 2 < faces.size():
			var a: Vector3 = xf * faces[i]
			var b: Vector3 = xf * faces[i + 1]
			var c: Vector3 = xf * faces[i + 2]
			i += 3
			var n: Vector3 = (b - a).cross(c - a)
			if n.length() < 1e-9:
				continue
			n = n.normalized()
			if absf(n.y) < 0.7:
				continue
			var mid: Vector3 = (a + b + c) / 3.0
			if mid.y > ymax:
				continue
			cells[_key(mid.x, mid.z)] = true


func _meshes(node: Node) -> Array:
	var out: Array = []
	if node is MeshInstance3D:
		out.append(node)
	for ch in node.get_children():
		out.append_array(_meshes(ch))
	return out


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": false})
	var vis := {}
	_collect(res["root"], vis, 2.5)
	var sat_root := Node3D.new()
	var stats := {"errors": []}
	RS._sat_collision(st, sat_root, stats)
	var sat := {}
	_collect(sat_root, sat, 1.5)
	var both := 0
	var vonly := 0
	var sonly := 0
	for k in vis:
		if sat.has(k):
			both += 1
		else:
			vonly += 1
	for k in sat:
		if not vis.has(k):
			sonly += 1
	print("G cells step=%.1f both=%d vis_only=%d sat_only=%d" % [STEP, both, vonly, sonly])
	var rows := PackedStringArray()
	for j in NZ:
		var line := ""
		for i in NX:
			var k := Vector2i(i, j)
			var v: bool = vis.has(k)
			var s: bool = sat.has(k)
			line += "*" if (v and s) else ("#" if v else ("o" if s else "."))
		rows.append(line)
	print("G grid_top=%.1f left=%.1f" % [Z0, X0])
	for r in rows:
		print("R " + r)
	var vx := [1e9, -1e9]
	var vz := [1e9, -1e9]
	for k in vis:
		vx[0] = minf(vx[0], X0 + k.x * STEP)
		vx[1] = maxf(vx[1], X0 + (k.x + 1) * STEP)
		vz[0] = minf(vz[0], Z0 + k.y * STEP)
		vz[1] = maxf(vz[1], Z0 + (k.y + 1) * STEP)
	print("G vis x=%.1f..%.1f z=%.1f..%.1f" % [vx[0], vx[1], vz[0], vz[1]])
	var sx := [1e9, -1e9]
	var sz := [1e9, -1e9]
	for k in sat:
		sx[0] = minf(sx[0], X0 + k.x * STEP)
		sx[1] = maxf(sx[1], X0 + (k.x + 1) * STEP)
		sz[0] = minf(sz[0], Z0 + k.y * STEP)
		sz[1] = maxf(sz[1], Z0 + (k.y + 1) * STEP)
	print("G sat x=%.1f..%.1f z=%.1f..%.1f" % [sx[0], sx[1], sz[0], sz[1]])
	quit()
