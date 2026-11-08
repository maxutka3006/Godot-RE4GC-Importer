extends SceneTree
## Every SMD bin of the village archives, sized and filtered for ground: flat (thin on Y) and wide
## (over MIN_W metres on X or Z). Both the .das and the five .dat blocks carry an SMD entry, and
## that entry is where the room geometry actually lives -- the standalone BIN entries are few.
const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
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
	for path in FILES:
		var c: Dictionary = P.open_container(path)
		if not c.get("ok", false):
			print("F %s OPEN FAIL" % path.get_file())
			continue
		var nb := 0
		var big := 0
		for e in c["entries"]:
			if String(e.get("tag", "")) != "SMD":
				continue
			var d: PackedByteArray = e["data"]
			var smd: Dictionary = SL.parse_csmd(d)
			if not smd.get("ok", false):
				print("F %s smd fail %s" % [path.get_file(), smd.get("error", "")])
				continue
			var n: int = int(smd.get("n_bin", 0))
			var offs: Array = []
			for i in n:
				offs.append(SL.bin_offset(d, smd, i))
			for i in n:
				var o: int = int(offs[i])
				var end: int = int(offs[i + 1]) if i + 1 < n else d.size()
				if o < 0 or end <= o or end - o < 0x40:
					continue
				nb += 1
				var m: Dictionary = MB.parse(d.slice(o, end))
				if not m.get("ok", false):
					continue
				var arrs: Array = []
				_collect(m, arrs, 0)
				var lo := Vector3(1e9, 1e9, 1e9)
				var hi := Vector3(-1e9, -1e9, -1e9)
				var nv := 0
				for v in arrs:
					var pa: PackedVector3Array = v
					for p in pa:
						lo = Vector3(minf(lo.x, p.x), minf(lo.y, p.y), minf(lo.z, p.z))
						hi = Vector3(maxf(hi.x, p.x), maxf(hi.y, p.y), maxf(hi.z, p.z))
						nv += 1
				if nv == 0:
					continue
				var sz: Vector3 = hi - lo
				var w: float = maxf(sz.x, sz.z) / 1000.0
				var h: float = sz.y / 1000.0
				var wmin: float = minf(sz.x, sz.z) / 1000.0
				if w >= MIN_W and h <= MAX_H:
					big += 1
					print("G %s bin=%d verts=%d w=%.1f h=%.1f wmin=%.1f y=(%.1f..%.1f)" % [
						path.get_file(), i, nv, w, h, wmin, lo.y / 1000.0, hi.y / 1000.0])
		print("F %s bins=%d flat_big=%d" % [path.get_file(), nb, big])
	quit(0)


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
