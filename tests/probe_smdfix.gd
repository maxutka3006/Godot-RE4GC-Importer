extends SceneTree
## After the count fix: every SMD in St1 must parse with only sane placements, and r100 must still
## assemble from its five blocks with the same mesh count as before.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DIR := "/home/user/workspace/re4data/St1"


func _check(name: String, d: PackedByteArray) -> void:
	var r: Dictionary = SL.parse_csmd(d)
	if not r.get("ok", false):
		print("V %s PARSE_FAIL %s" % [name, str(r.get("error", ""))])
		return
	var ws: Array = r.get("works", [])
	var bad := 0
	var lo := Vector3(1e30, 1e30, 1e30)
	var hi := Vector3(-1e30, -1e30, -1e30)
	for w in ws:
		var p: Vector3 = w["pos"]
		if not (is_finite(p.x) and is_finite(p.y) and is_finite(p.z) and p.length() < 2.0e6):
			bad += 1
			continue
		lo = Vector3(minf(lo.x, p.x), minf(lo.y, p.y), minf(lo.z, p.z))
		hi = Vector3(maxf(hi.x, p.x), maxf(hi.y, p.y), maxf(hi.z, p.z))
	print("V %-14s works=%3d n_model=%3d groups=%-22s bad=%d lo=%s hi=%s" % [
		name, ws.size(), int(r.get("n_model", 0)), str(r.get("groups", [])), bad,
		"(%.0f, %.0f, %.0f)" % [lo.x, lo.y, lo.z], "(%.0f, %.0f, %.0f)" % [hi.x, hi.y, hi.z]])


func _initialize() -> void:
	for n in ["r101.das", "r100.das", "r100_00.dat", "r100_01.dat", "r100_02.dat",
			"r100_03.dat", "r100_04.dat"]:
		var g: Dictionary = P.open_container(DIR + "/" + n)
		if not g.get("ok", false):
			print("V %s open_fail" % n)
			continue
		for it in g.get("entries", []):
			if str(it.get("tag", "")) != "SMD":
				continue
			_check(n, it["data"])
	var st: Dictionary = SL.load_stage(DIR + "/r100.das")
	var t0 := Time.get_ticks_msec()
	var res: Dictionary = RS.build(st, {"textures": false, "block_area": -1})
	var stats: Dictionary = res.get("stats", {})
	print("V build ok=%s meshes=%d tris=%d placed=%d err=%s ms=%d" % [
		str(res.get("ok", false)), int(stats.get("meshes", 0)), int(stats.get("tris", 0)),
		int(stats.get("placed", 0)), str((stats.get("errors", []) as Array).size()),
		Time.get_ticks_msec() - t0])
	quit()
