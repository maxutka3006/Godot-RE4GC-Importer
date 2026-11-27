extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"
const OUT = "/home/user/workspace/frames/"
const CELL := 1.0

var parts: Array = []
var lo := Vector2.ZERO
var w := 0
var h := 0
var grid_a := PackedByteArray()
var grid_b := PackedByteArray()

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
	if maxx - minx > 4000 or maxy - miny > 4000:
		return
	for gy in range(max(miny, 0), min(maxy, h - 1) + 1):
		for gx in range(max(minx, 0), min(maxx, w - 1) + 1):
			var p := Vector2(lo.x + (gx + 0.5) * CELL, lo.y + (gy + 0.5) * CELL)
			if _in_tri(p, pa, pb, pc):
				g[gy * w + gx] = 1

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
	print("H meshes=", parts.size())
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
			var n := order.size() / 3
			for t in n:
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
				bmin.x = min(bmin.x, a.x)
				bmin.y = min(bmin.y, a.z)
				bmax.x = max(bmax.x, a.x)
				bmax.y = max(bmax.y, a.z)
	print("H tris=", tris.size(), " bounds=", bmin, " .. ", bmax)
	lo = bmin
	w = int(ceil((bmax.x - bmin.x) / CELL)) + 1
	h = int(ceil((bmax.y - bmin.y) / CELL)) + 1
	grid_a.resize(w * h)
	grid_b.resize(w * h)
	var ground_n := 0
	var ymin := 1e9
	var ymax := -1e9
	for t in tris:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var nn: Vector3 = t[3]
		_raster(grid_b, a, b, c)
		var cy := (a.y + b.y + c.y) / 3.0
		if absf(nn.y) > 0.6 and cy < 6.0:
			_raster(grid_a, a, b, c)
			ground_n += 1
			ymin = min(ymin, cy)
			ymax = max(ymax, cy)
	print("H ground_tris=", ground_n, " y=", ymin, "..", ymax)
	var ma := 0
	var mb := 0
	for i in w * h:
		if grid_a[i] == 1:
			ma += 1
		if grid_b[i] == 1:
			mb += 1
	print("H cells=", w * h, " ground=", ma, " any=", mb)
	# flood from border on uncovered ground cells -> outside
	var outside := PackedByteArray()
	outside.resize(w * h)
	var stack: Array = []
	for gx in w:
		stack.append(gx)
		stack.append((h - 1) * w + gx)
	for gy in h:
		stack.append(gy * w)
		stack.append(gy * w + (w - 1))
	while stack.size() > 0:
		var i: int = stack.pop_back()
		if i < 0 or i >= w * h:
			continue
		if outside[i] == 1 or grid_a[i] == 1:
			continue
		outside[i] = 1
		var x := i % w
		@warning_ignore("integer_division")
		var y := i / w
		if x > 0:
			stack.append(i - 1)
		if x < w - 1:
			stack.append(i + 1)
		if y > 0:
			stack.append(i - w)
		if y < h - 1:
			stack.append(i + w)
	# connected holes = uncovered, not outside
	var seen := PackedByteArray()
	seen.resize(w * h)
	var holes: Array = []
	for i in w * h:
		if grid_a[i] == 1 or outside[i] == 1 or seen[i] == 1:
			continue
		var q: Array = [i]
		seen[i] = 1
		var cells: Array = []
		var sx := 0.0
		var sz := 0.0
		var hx0 := 1e9
		var hx1 := -1e9
		var hz0 := 1e9
		var hz1 := -1e9
		while q.size() > 0:
			var j: int = q.pop_back()
			cells.append(j)
			var jx := j % w
			@warning_ignore("integer_division")
			var jy := j / w
			var wx := lo.x + (jx + 0.5) * CELL
			var wz := lo.y + (jy + 0.5) * CELL
			sx += wx
			sz += wz
			hx0 = min(hx0, wx)
			hx1 = max(hx1, wx)
			hz0 = min(hz0, wz)
			hz1 = max(hz1, wz)
			for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var dd: Vector2i = d
				var nx: int = jx + dd.x
				var ny: int = jy + dd.y
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var k: int = ny * w + nx
				if grid_a[k] == 1 or outside[k] == 1 or seen[k] == 1:
					continue
				seen[k] = 1
				q.append(k)
		var area := cells.size() * CELL * CELL
		if area >= 4.0:
			holes.append({"area": area, "x": sx / cells.size(), "z": sz / cells.size(),
				"w": hx1 - hx0 + CELL, "d": hz1 - hz0 + CELL})
	holes.sort_custom(func(p, q): return p["area"] > q["area"])
	print("H holes=", holes.size())
	for i in min(holes.size(), 15):
		var o: Dictionary = holes[i]
		print("HOLE area=%.1f centre=(%.1f, %.1f) size=%.1fx%.1f" % [o["area"], o["x"], o["z"], o["w"], o["d"]])
	# map
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var i := y * w + x
			var col := Color(0.08, 0.09, 0.10)
			if grid_b[i] == 0:
				col = Color(0.45, 0.10, 0.10)
			elif grid_a[i] == 1:
				col = Color(0.55, 0.58, 0.55)
			elif outside[i] == 0:
				col = Color(0.95, 0.30, 0.10)
			img.set_pixel(x, y, col)
	img.save_png(OUT + "holes_map.png")
	print("MAP ", OUT, "holes_map.png ", w, "x", h)
	print("DONE")
	quit()
