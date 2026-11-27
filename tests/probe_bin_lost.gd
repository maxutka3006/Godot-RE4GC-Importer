extends SceneTree
## Are the standalone BIN entries of r101 geometry the works do not reference?
## Each one is parsed and measured the same way the ground probe measured SMD bins.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	var _st: Dictionary = SL.load_stage(PATH)
	var das: Dictionary = RS.P.open_container(PATH)
	var ents: Array = das.get("entries", [])
	print("B entries=", ents.size())
	for e in ents:
		if str(e.get("tag", "")) != "BIN":
			continue
		var raw: Variant = e.get("data", null)
		if not (raw is PackedByteArray):
			print("B idx=", e.get("index"), " no data")
			continue
		var data: PackedByteArray = raw
		var m: Dictionary = MB.parse(data)
		var tag := "idx=%d size=%d" % [int(e["index"]), data.size()]
		if not m.get("ok", false):
			print("B ", tag, " PARSE FAIL")
			continue
		var lo := Vector3(1e9, 1e9, 1e9)
		var hi := Vector3(-1e9, -1e9, -1e9)
		var nv := 0
		var parts: Array = m.get("parts", [])
		for pi in parts.size():
			var a: Dictionary = MB.surface_arrays(m, pi)
			if not a.has("vertices"):
				continue
			var vs: PackedVector3Array = a["vertices"]
			nv += vs.size()
			for v in vs:
				lo = lo.min(v)
				hi = hi.max(v)
		var sz: Vector3 = hi - lo
		print("B %s parts=%d verts=%d box=%.1fx%.1fx%.1f y=%.1f..%.1f" % [
			tag, parts.size(), nv, sz.x, sz.y, sz.z, lo.y, hi.y])
	quit()
