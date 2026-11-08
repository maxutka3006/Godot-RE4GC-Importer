extends SceneTree
## The .das of r100 holds its own SMD works besides the five .dat blocks; this measures whether
## they add anything or merely repeat what the blocks already place.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const P = preload("res://re4/RE4BinaryParser.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": false})
	var root: Node3D = res.root
	get_root().add_child(root)
	var nodes: Array = []
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		nodes.append((mi as MeshInstance3D).global_position)
	print("R built placed=%d nodes=%d" % [int(res.stats.get("placed", 0)), nodes.size()])
	var das: Dictionary = P.open_container(PATH)
	var k := 0
	for e in das.get("entries", []):
		if str(e.get("tag", "")) != "SMD":
			continue
		k += 1
		var smd: Dictionary = SL.parse_csmd(e["data"])
		if not smd.get("ok", false):
			print("S #%d parse failed: %s" % [k, str(smd.get("error", ""))])
			continue
		var near1 := 0
		var near5 := 0
		var far := 0
		var minfar := 1e30
		var n := 0
		var lo := Vector3(1e30, 1e30, 1e30)
		var hi := Vector3(-1e30, -1e30, -1e30)
		for w in smd.get("works", []):
			if int(w["work_no"]) == SL.WORK_NO_UNUSED:
				continue
			var wpos: Vector3 = SL.record_transform(w, SL.MM_PER_METER, false).origin
			lo = lo.min(wpos)
			hi = hi.max(wpos)
			var best := 1e30
			for q in nodes:
				var dd: float = wpos.distance_to(q)
				if dd < best:
					best = dd
			n += 1
			if best <= 1.0:
				near1 += 1
			elif best <= 5.0:
				near5 += 1
			else:
				far += 1
				if best < minfar:
					minfar = best
		print("S #%d n_model=%d works=%d near1=%d near5=%d far=%d minfar=%.2f" % [
				k, int(smd.get("n_model", 0)), n, near1, near5, far, minfar if far > 0 else -1.0])
		print("S #%d box lo=(%.1f, %.1f, %.1f) hi=(%.1f, %.1f, %.1f)" % [
				k, lo.x, lo.y, lo.z, hi.x, hi.y, hi.z])
	print("R done")
	quit()
