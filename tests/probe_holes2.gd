extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"
const OUT = "/home/user/workspace/frames/"
const CELL := 0.5
const DILATE := 4

var parts: Array = []
var lo := Vector2.ZERO
var w := 0
var h := 0
var ground := PackedByteArray()
var anyb := PackedByteArray()
var foot := PackedByteArray()

func _initialize() -> void:
	_go()

func _wx(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t

func _collect(n: Node) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		parts.append(n)
	for c in n.get_children():
		_collect(c)

func _in_tri(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d1 := (p.x - b.x) * (a.y - b.y) - (a.x - b.x) * (p.y - b.y)
	var d2 := (p.x - c.x) * (b.y - c.y) - (b.x - c.x) * (p.y - c.y)
	var d3 := (p.x - a.x) * (c.y - a.y) - (c.x - a.x) * (p.y - a.y)
	var neg := d1 < 0.0 or d2 < 0.0 or d3 < 0.0
	var pos := d1 > 0.0 or d2 > 0.0 or d3 > 0.0
	return not (neg and pos)

func _raster(g: PackedByteArray, a: Vector3, b: Vector3, c: Vector3) -> void:
	var pa := Vector2(a.x, a.z)
	var pb := Vector2(b.x, b.z)
	var pc := Vector2(c.x, c.z)
	var minx := int(floor((min(pa.x, min(pb.x, pc.x)) - lo.x) / CELL))
	var maxx := int(ceil((max(pa.x, max(pb.x, pc.x)) - lo.x) / CELL))
	var miny := int(floor((min(pa.y, min(pb.y, pc.y)) - lo.y) / CELL))
	var maxy := int(ceil((max(pa.y, max(pb.y, pc.y)) - lo.y) / CELL))
	if maxx - minx > 6000 or maxy - miny > 6000:
		return
	for gy in range(max(miny, 0), min(maxy, h - 1) + 1):
		for gx in range(max(minx, 0), min(maxx, w - 1) + 1):
			var p := Vector2(lo.x + (gx + 0.5) * CELL, lo.y + (gy + 0.5) * CELL)
			if _in_tri(p, pa, pb, pc):
				g[gy * w + gx] = 1

func _dilate(src: PackedByteArray, passes: int) -> PackedByteArray:
	var cur := src
	for k in passes:
		var nxt := PackedByteArray()
		nxt.resize(w * h)
		for y in h:
			for x in w:
				var i := y * w + x
				if cur[i] == 1:
					nxt[i] = 1
					continue
				if x > 0 and cur[i - 1] == 1:
					nxt[i] = 1
				elif x < w - 1 and cur[i + 1] == 1:
					nxt[i] = 1
				elif y > 0 and cur[i - w] == 1:
					nxt[i] = 1
				elif y < h - 1 and cur[i + w] == 1:
					nxt[i] = 1
		cur = nxt
	return cur

func _go() -> void:
	var st: Dictionary = SL.load_stage(DAS)
	if not st.get("ok", false):
		print("H load fail")
		quit()
		return
	var res: Dictionary = RS.build(st, {"textures": false, "empty_grey": false})
	var room: Node3D = res.root
	root.add_child(room)
	_collect(room)
	var tris: Array = []
	var bmin := Vector2(1e9, 1e9)
	var bmax := Vector2(-1e9, -1e9)
	for mi in parts:
		var xf: Transform3D = _wx(mi)
		var mesh: Mesh = (mi as MeshInstance3D).mesh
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
				tris.append([a, b, c, nn])
				bmin.x = min(bmin.x, min(a.x, min(b.x, c.x)))
				bmin.y = min(bmin.y, min(a.z, min(b.z, c.z)))
				bmax.x = max(bmax.x, max(a.x, max(b.x, c.x)))
				bmax.y = max(bmax.y, max(a.z, max(b.z, c.z)))
	lo = bmin
	w = int(ceil((bmax.x - bmin.x) / CELL)) + 1
	h = int(ceil((bmax.y - bmin.y) / CELL)) + 1
	ground.resize(w * h)
	anyb.resize(w * h)
	var n_ground := 0
	for t in tris:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var nn: Vector3 = t[3]
		_raster(anyb, a, b, c)
		if absf(nn.y) > 0.6:
			_raster(ground, a, b, c)
			n_ground += 1
	foot = _dilate(ground, DILATE)
	var ng := 0
	var nf := 0
	var na := 0
	for i in w * h:
		if ground[i] == 1:
			ng += 1
		if foot[i] == 1:
			nf += 1
		if anyb[i] == 1:
			na += 1
	print("H grid=", w, "x", h, " cell=", CELL, " ground_m2=", ng * CELL * CELL,
		" foot_m2=", nf * CELL * CELL, " any_m2=", na * CELL * CELL, " ground_tris=", n_ground)
	var seen := PackedByteArray()
	seen.resize(w * h)
	var holes: Array = []
	for i in w * h:
		if foot[i] == 0 or ground[i] == 1 or seen[i] == 1:
			continue
		var q: Array = [i]
		seen[i] = 1
		var cnt := 0
		var sx := 0.0
		var sz := 0.0
		var x0 := 1e9
		var x1 := -1e9
		var z0 := 1e9
		var z1 := -1e9
		while q.size() > 0:
			var j: int = q.pop_back()
			cnt += 1
			var jx := j % w
			@warning_ignore("integer_division")
			var jy := j / w
			var wx := lo.x + (jx + 0.5) * CELL
			var wz := lo.y + (jy + 0.5) * CELL
			sx += wx
			sz += wz
			x0 = min(x0, wx)
			x1 = max(x1, wx)
			z0 = min(z0, wz)
			z1 = max(z1, wz)
			for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var dd: Vector2i = d
				var nx: int = jx + dd.x
				var ny: int = jy + dd.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var k: int = ny * w + nx
				if foot[k] == 0 or ground[k] == 1 or seen[k] == 1:
					continue
				seen[k] = 1
				q.append(k)
		var area := cnt * CELL * CELL
		if area >= 0.5:
			holes.append({"area": area, "x": sx / cnt, "z": sz / cnt,
				"w": x1 - x0 + CELL, "d": z1 - z0 + CELL})
	holes.sort_custom(func(p, q): return p["area"] > q["area"])
	var tot := 0.0
	for o in holes:
		tot += o["area"]
	print("H holes=", holes.size(), " total_m2=", tot)
	for i in min(holes.size(), 20):
		var o: Dictionary = holes[i]
		print("HOLE area=%.2f centre=(%.1f, %.1f) size=%.1fx%.1f" % [o["area"], o["x"], o["z"], o["w"], o["d"]])
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var i := y * w + x
			var col := Color(0.10, 0.10, 0.12)
			if foot[i] == 1 and ground[i] == 0:
				col = Color(0.95, 0.25, 0.10)
			elif ground[i] == 1:
				col = Color(0.62, 0.64, 0.60)
			elif anyb[i] == 1:
				col = Color(0.16, 0.20, 0.26)
			img.set_pixel(x, y, col)
	img.resize(w * 4, h * 4, Image.INTERPOLATE_NEAREST)
	img.save_png(OUT + "holes2_map.png")
	print("MAP ", w, "x", h)
	print("DONE")
	quit()
