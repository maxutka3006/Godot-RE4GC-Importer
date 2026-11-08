extends SceneTree
## Looks for a ground-sized flat mesh in the village archives. Every BIN entry of every file it is
## given is parsed with MeshBuilder; its AABB is taken straight from the vertex arrays, so the
## result does not depend on how a prim names them. A candidate is flat (thin on Y) and wide
## (more than MIN_W metres on X or Z), which is what a terrain floor looks like.
const P = preload("res://re4/RE4BinaryParser.gd")
const MB = preload("res://re4/MeshBuilder.gd")

const MIN_W := 10.0
const MAX_H := 3.0

const FILES := [
	"/home/user/workspace/re4data/St1/r101.das",
	"/home/user/workspace/re4data/St1/r100.das",
	"/home/user/workspace/re4data/St1/r100_00.dat",
	"/home/user/workspace/re4data/St1/r100_01.dat",
	"/home/user/workspace/re4data/St1/r100_02.dat",
	"/home/user/workspace/re4data/St1/r100_03.dat",
	"/home/user/workspace/re4data/St1/r100_04.dat",
]


func _initialize() -> void:
	var diag := true
	for path in FILES:
		var c: Dictionary = P.open_container(path)
		if not c.get("ok", false):
			print("F %s OPEN FAIL %s" % [path.get_file(), c.get("error", "")])
			continue
		var nb := 0
		var big := 0
		for e in c["entries"]:
			if String(e.get("tag", "")) != "BIN":
				continue
			var b: PackedByteArray = e["data"]
			if b.size() < 0x40:
				continue
			nb += 1
			var m: Dictionary = MB.parse(b)
			if not m.get("ok", false):
				continue
			if diag:
				print("D keys=", m.keys())
				diag = false
			var arrs: Array = []
			_collect(m, arrs, 0)
			var lo := Vector3(1e9, 1e9, 1e9)
			var hi := Vector3(-1e9, -1e9, -1e9)
			var n := 0
			for v in arrs:
				var pa: PackedVector3Array = v
				for p in pa:
					lo = Vector3(minf(lo.x, p.x), minf(lo.y, p.y), minf(lo.z, p.z))
					hi = Vector3(maxf(hi.x, p.x), maxf(hi.y, p.y), maxf(hi.z, p.z))
					n += 1
			if n == 0:
				continue
			var sz: Vector3 = hi - lo
			# The parser works in millimetres, so the AABB is in millimetres too.
			var w: float = maxf(sz.x, sz.z) / 1000.0
			var h: float = sz.y / 1000.0
			if w >= MIN_W and h <= MAX_H:
				big += 1
				print("G %s bin=%d verts=%d size=%.1fx%.1fx%.1f min=(%.1f,%.1f,%.1f)" % [
					path.get_file(), int(e.get("index", -1)), n, w, h, minf(sz.x, sz.z) / 1000.0,
					lo.x / 1000.0, lo.y / 1000.0, lo.z / 1000.0])
		print("F %s bins=%d flat_big=%d" % [path.get_file(), nb, big])
	quit(0)


## Collects every PackedVector3Array found under `d`, whatever the key is called.
func _collect(d: Variant, out: Array, depth: int) -> void:
	if depth > 4:
		return
	if d is PackedVector3Array:
		out.append(d)
		return
	if d is Array:
		for x in d:
			_collect(x, out, depth + 1)
		return
	if d is Dictionary:
		for k in d:
			_collect(d[k], out, depth + 1)
