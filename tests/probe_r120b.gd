extends SceneTree
## What r120's one SMD holds: how many records, how they spread over the bins, and which bin
## covers the ground. The question the reader asked: the terrain shows up as a single piece,
## so either one record carries it or the game tiles it some other way.
const SL = preload("res://re4/StageLoader.gd")
const P = preload("res://re4/RE4BinaryParser.gd")

const PATH := "/home/user/workspace/re4data/St1/r120.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var smd: Dictionary = st.get("common_smd", {})
	print("S ok=%s blocks=%d warnings=%s" % [st.get("ok"), st.get("blocks", []).size(), str(st.get("warnings", []))])
	print("S smd version=%d flag=%d n_model=%d bin=%d tpl=%d mot=%d" % [smd.get("version", 0),
			smd.get("flag", 0), smd.get("n_model", 0), smd.get("n_bin", 0), smd.get("n_tpl", 0),
			smd.get("n_motion", 0)])
	var works: Array = smd.get("works", [])
	var used: int = 0
	var by_bin: Dictionary = {}
	var bmin := Vector3(1e9, 1e9, 1e9)
	var bmax := Vector3(-1e9, -1e9, -1e9)
	for w in works:
		if w["work_no"] == 0xFF:
			continue
		used += 1
		var b: int = int(w["bin"])
		if not by_bin.has(b):
			by_bin[b] = {"n": 0, "pos": [], "big": 0}
		by_bin[b]["n"] = int(by_bin[b]["n"]) + 1
		(by_bin[b]["pos"] as Array).append(w["pos"])
		var p: Vector3 = w["pos"] * 0.001
		bmin = Vector3(minf(bmin.x, p.x), minf(bmin.y, p.y), minf(bmin.z, p.z))
		bmax = Vector3(maxf(bmax.x, p.x), maxf(bmax.y, p.y), maxf(bmax.z, p.z))
	print("S works=%d used=%d bins_used=%d" % [works.size(), used, by_bin.size()])
	print("S room box %s .. %s" % [str(bmin.snapped(Vector3.ONE * 0.1)), str(bmax.snapped(Vector3.ONE * 0.1))])
	var keys: Array = by_bin.keys()
	keys.sort()
	for b in keys:
		var e: Dictionary = by_bin[b]
		var ps: Array = e["pos"]
		var lo := Vector3(1e9, 1e9, 1e9)
		var hi := Vector3(-1e9, -1e9, -1e9)
		for q in ps:
			var v: Vector3 = q * 0.001
			lo = Vector3(minf(lo.x, v.x), minf(lo.y, v.y), minf(lo.z, v.z))
			hi = Vector3(maxf(hi.x, v.x), maxf(hi.y, v.y), maxf(hi.z, v.z))
		print("B bin=%d records=%d span=%s..%s" % [b, int(e["n"]),
				str(lo.snapped(Vector3.ONE * 0.1)), str(hi.snapped(Vector3.ONE * 0.1))])
	quit()
