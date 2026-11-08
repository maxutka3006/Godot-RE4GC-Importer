extends SceneTree
## ASCII map of the imported geometry around the spot the game stands Leon on in room 101
## (debug HUD prints P[-9700,0,1963], so the point is (-9.7, 0.0, 1.963) m in room units).
## '#' is a floor-ish triangle (normal pointing up), '+' any other triangle, '.' nothing.
## The cell under Leon is marked 'L'.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"

const X0 := -16.0
const Z0 := -4.0
const STEP := 0.5
const N := 27


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": false, "lights": false})
	var root: Node3D = res.root
	get_root().add_child(root)
	await process_frame

	var mis: Array = root.find_children("*", "MeshInstance3D", true, false)
	var tris: Array = []
	for mi in mis:
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m == null:
			continue
		var xf: Transform3D = (mi as MeshInstance3D).global_transform
		for s in m.get_surface_count():
			var arr: Array = m.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if arr[Mesh.ARRAY_INDEX] is PackedInt32Array:
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				if idx.size() >= 3:
					for t in range(0, idx.size() - 2, 3):
						tris.append([xf * v[idx[t]], xf * v[idx[t + 1]], xf * v[idx[t + 2]]])
					continue
			for t in range(0, v.size() - 2, 3):
				tris.append([xf * v[t], xf * v[t + 1], xf * v[t + 2]])
	print("M meshes=", mis.size(), " tris=", tris.size())

	var win: Array = []
	for tr in tris:
		var a: Vector3 = tr[0]
		var b: Vector3 = tr[1]
		var c: Vector3 = tr[2]
		var lo_x: float = minf(a.x, minf(b.x, c.x))
		var hi_x: float = maxf(a.x, maxf(b.x, c.x))
		var lo_z: float = minf(a.z, minf(b.z, c.z))
		var hi_z: float = maxf(a.z, maxf(b.z, c.z))
		if hi_x < X0 or lo_x > X0 + N * STEP or hi_z < Z0 or lo_z > Z0 + N * STEP:
			continue
		win.append(tr)
	print("M window tris=", win.size())

	var rows := PackedStringArray()
	for j in N:
		var z: float = Z0 + (j + 0.5) * STEP
		var line := ""
		for i in N:
			var x: float = X0 + (i + 0.5) * STEP
			var ch := "."
			for tr in win:
				var a: Vector3 = tr[0]
				var b: Vector3 = tr[1]
				var c: Vector3 = tr[2]
				if not _hit(a, b, c, x, z):
					continue
				var n: Vector3 = (b - a).cross(c - a)
				if absf(n.y) > n.length() * 0.35:
					ch = "#"
					break
				ch = "+"
			line += ch
		rows.append(line)

	var lx: int = int(floor((-9.7 - X0) / STEP))
	var lz: int = int(floor((1.963 - Z0) / STEP))
	if lx >= 0 and lx < N and lz >= 0 and lz < N:
		var s: String = rows[lz]
		rows[lz] = s.substr(0, lx) + "L" + s.substr(lx + 1)
	for j in N:
		print("M %6.2f |%s|" % [Z0 + (j + 0.5) * STEP, rows[j]])
	quit()


func _hit(a: Vector3, b: Vector3, c: Vector3, px: float, pz: float) -> bool:
	var d: float = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
	if absf(d) < 1e-9:
		return false
	var l1: float = ((b.z - c.z) * (px - c.x) + (c.x - b.x) * (pz - c.z)) / d
	var l2: float = ((c.z - a.z) * (px - c.x) + (a.x - c.x) * (pz - c.z)) / d
	var l3: float = 1.0 - l1 - l2
	return l1 >= 0.0 and l2 >= 0.0 and l3 >= 0.0
