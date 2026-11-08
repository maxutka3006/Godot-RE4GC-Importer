extends SceneTree
## r100 primitive census in both units: stats.n_poly is what the game's DBG_ROOM_WIRE_DISP shows as
## "Poly", stats.triangles is what our mesh expands to, so the port's 331118 can be matched properly.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _line(tag: String, s: Dictionary) -> void:
	print("P %s placed=%d tris=%d n_poly=%d quads=%d ptris=%d strips=%d sverts=%d err=%d" % [
		tag, int(s.get("placed", 0)), int(s.get("triangles", 0)), int(s.get("n_poly", 0)),
		int(s.get("quads", 0)), int(s.get("plain_tris", 0)), int(s.get("strips", 0)),
		int(s.get("strip_verts", 0)), (s.get("errors", []) as Array).size()])


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	_line("all", RS.build(st, {"room_works": false}).get("stats", {}))
	for b in 5:
		_line("block%d" % b, RS.build(st, {"room_works": false, "block": b}).get("stats", {}))
	print("P done")
	quit()
