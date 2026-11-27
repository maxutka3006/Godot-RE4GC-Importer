extends SceneTree
## Is there imported geometry under the point where the game stands Leon? The HUD of the debug
## build puts him at P[-9700, 0, 1963], i.e. (-9.7, 0.0, 1.963) in room 101. Every triangle of the
## built room is projected onto a 1 m grid and the topmost hit per cell is kept, so one pass gives
## both the single point and the room-wide coverage.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"

const X0 := -40.0
const Z0 := -40.0
const N := 81
const STEP := 1.0


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var total := 0
	var unused := 0
	for blk in st["blocks"]:
		var smd: Dictionary = blk.get("smd", {})
		for w in smd.get("works", []):
			total += 1
			if int(w.get("work_no", -1)) == SL.WORK_NO_UNUSED:
				unused += 1
	print("W work_records=", total, " unused=0x", "%02x" % SL.WORK_NO_UNUSED, " count=", unused)
	var res: Dictionary = RS.build(st, {"textures": false, "etc_models": true})
	if not bool(res.get("ok", false)):
		print("W build fail ", res.get("error", ""))
		quit()
		return
	var root: Node3D = res["root"]
	var top := PackedFloat32Array()
	top.resize(N * N)
	for i in N * N:
		top[i] = -1e9
	var tris := 0
	var stack: Array = [root]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is MeshInstance3D):
			continue
		var mi := n as MeshInstance3D
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		var xf: Transform3D = mi.global_transform
		for s in mesh.get_surface_count():
			var arr: Array = mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if verts.size() < 3:
				continue
			var raw = arr[Mesh.ARRAY_INDEX]
			var idx := PackedInt32Array()
			if raw != null:
				idx = raw
			@warning_ignore("integer_division")
			var ntri: int = int(idx.size() / 3) if idx.size() > 0 else int(verts.size() / 3)
			for t in ntri:
				var ia: int
				var ib: int
				var ic: int
				if idx.size() > 0:
					ia = idx[t * 3]
					ib = idx[t * 3 + 1]
					ic = idx[t * 3 + 2]
				else:
					ia = t * 3
					ib = t * 3 + 1
					ic = t * 3 + 2
				var a: Vector3 = xf * verts[ia]
				var b: Vector3 = xf * verts[ib]
				var c: Vector3 = xf * verts[ic]
				tris += 1
				var minx: float = minf(a.x, minf(b.x, c.x))
				var maxx: float = maxf(a.x, maxf(b.x, c.x))
				var minz: float = minf(a.z, minf(b.z, c.z))
				var maxz: float = maxf(a.z, maxf(b.z, c.z))
				var i0: int = int(floor((minx - X0) / STEP))
				var i1: int = int(ceil((maxx - X0) / STEP))
				var j0: int = int(floor((minz - Z0) / STEP))
				var j1: int = int(ceil((maxz - Z0) / STEP))
				if i1 < 0 or j1 < 0 or i0 >= N or j0 >= N:
					continue
				i0 = maxi(i0, 0)
				j0 = maxi(j0, 0)
				i1 = mini(i1, N - 1)
				j1 = mini(j1, N - 1)
				var d: float = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
				if absf(d) < 1e-9:
					continue
				for j in range(j0, j1 + 1):
					var pz: float = Z0 + (float(j) + 0.5) * STEP
					for i in range(i0, i1 + 1):
						var px: float = X0 + (float(i) + 0.5) * STEP
						var w1: float = ((b.z - c.z) * (px - c.x) + (c.x - b.x) * (pz - c.z)) / d
						var w2: float = ((c.z - a.z) * (px - c.x) + (a.x - c.x) * (pz - c.z)) / d
						var w3: float = 1.0 - w1 - w2
						if w1 < -0.001 or w2 < -0.001 or w3 < -0.001:
							continue
						var y: float = w1 * a.y + w2 * b.y + w3 * c.y
						var k: int = j * N + i
						if y > top[k]:
							top[k] = y
	var hit := 0
	var ymin := 1e9
	var ymax := -1e9
	for k in N * N:
		if top[k] > -1e8:
			hit += 1
			ymin = minf(ymin, top[k])
			ymax = maxf(ymax, top[k])
	print("W tris=", tris, " cells_hit=", hit, " of ", N * N,
		" y=", snappedf(ymin, 0.01), "..", snappedf(ymax, 0.01))
	# the point the game stands Leon on
	for probe in [Vector2(-9.7, 1.963), Vector2(-9.0, 2.0), Vector2(-10.0, 2.0), Vector2(0.0, 0.0)]:
		var i: int = int(floor((probe.x - X0) / STEP))
		var j: int = int(floor((probe.y - Z0) / STEP))
		var txt := "none"
		if i >= 0 and j >= 0 and i < N and j < N and top[j * N + i] > -1e8:
			txt = "y=%.3f" % top[j * N + i]
		print("W point (", probe.x, ", ", probe.y, ") -> ", txt)
	quit()
