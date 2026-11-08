extends SceneTree
## Does block_area_pos reproduce the block set that block_area=0 gave? The start point must land
## in area 0 and the build must come out identical to the explicit number.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var start := Vector3(-99.685 * 1000.0, 1.2 * 1000.0, -1.343 * 1000.0)
	for o in [{"block_area": 0}, {"block_area_pos": start}, {}]:
		var r: Dictionary = RS.build(stage, o)
		if not bool(r.get("ok", false)):
			print("K %s failed: %s" % [str(o.keys()), str(r.get("errors", []))])
			continue
		var s: Dictionary = r.get("stats", {})
		print("K %-22s placed=%d meshes=%d tris=%d" % [
			str(o.keys()), int(s.get("placed", -1)), int(s.get("meshes", -1)), int(s.get("tris", -1))])
	quit()
