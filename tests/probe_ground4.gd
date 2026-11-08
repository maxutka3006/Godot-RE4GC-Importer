extends SceneTree
## Ground search, take four. Vertices are read through MeshBuilder.position, which applies the
## model's `shift`; the raw surface array skips it. Millimetres are turned into metres at the end.
## A sample is printed first so the scale can be checked against a known model (w184 = 29.6 m).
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
	var sampled := false
	for path in FILES:
		var c: Dictionary = P.open_container(path)
		if not c.get("ok", false):
			continue
		var nb := 0
		var big := 0
		var widest := 0.0
		for e in c["entries"]:
			if String(e.get("tag", "")) != "SMD":
				continue
			var d: PackedByteArray = e["data"]
			var smd: Dictionary = SL.parse_csmd(d)
			if not smd.get("ok", false):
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
				var nv: int = int(m.get("n_vtx", 0))
				if nv <= 0:
					continue
				var lo := Vector3(1e9, 1e9, 1e9)
				var hi := Vector3(-1e9, -1e9, -1e9)
				for vi in nv:
					var p: Vector3 = MB.position(m, vi)
					lo = Vector3(minf(lo.x, p.x), minf(lo.y, p.y), minf(lo.z, p.z))
					hi = Vector3(maxf(hi.x, p.x), maxf(hi.y, p.y), maxf(hi.z, p.z))
				if not sampled:
					print("D sample %s bin=%d n_vtx=%d shift=%s p0=%s p1=%s" % [
						path.get_file(), i, nv, str(m.get("shift")), str(MB.position(m, 0)),
						str(MB.position(m, mini(1, nv - 1)))])
					sampled = true
				var sz: Vector3 = hi - lo
				var w: float = maxf(sz.x, sz.z) 
				var h: float = sz.y 
				var wmin: float = minf(sz.x, sz.z) 
				widest = maxf(widest, w)
				if w >= MIN_W and h <= MAX_H:
					big += 1
					print("G %s bin=%d verts=%d w=%.1f h=%.1f wmin=%.1f y=(%.1f..%.1f) x=(%.1f..%.1f) z=(%.1f..%.1f)" % [
						path.get_file(), i, nv, w, h, wmin, lo.y , hi.y ,
						lo.x , hi.x , lo.z , hi.z ])
		print("F %s bins=%d flat_big=%d widest=%.1f" % [path.get_file(), nb, big, widest])
	quit(0)
