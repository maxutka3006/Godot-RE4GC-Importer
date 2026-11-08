extends SceneTree
## Which trigger area does the start point fall in? checkBlockArea adds +200 to the Y of the
## position and tests it against the BLK BlockArea volumes; this prints every volume and the one
## the start lands in, so the block set stops being a guess.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var blk: Dictionary = RS.blk_areas(stage)
	var boxes: Array = blk.get("boxes", [])
	print("H boxes=%d areas=%d blocks=%d map=%s" % [boxes.size(), int(blk.get("areas", 0)),
		int(blk.get("blocks", 0)), str(blk.get("map", {}))])
	for b in boxes:
		print("H area=%d type=%d be=%d flags=%d pri=%d floor=%.2f h=%.2f pts=%s" % [
			int(b["area"]), int(b["type"]), int(b["be"]), int(b["flags"]), int(b["pri"]),
			float(b["floor"]), float(b["height"]), str(b["points"])])
	for p in [Vector3(-99.685, 1.2, -1.343), Vector3(-60.0, 1.2, -20.0), Vector3(20.0, 1.2, 0.0)]:
		# the BLK stores the volumes in thousandths of a metre, same as the work scale of 0.001
		var q := Vector3(p.x * 1000.0, p.y * 1000.0, p.z * 1000.0)
		var a: Dictionary = RS.blk_area_at(boxes, q)
		print("H start=(%.1f, %.1f, %.1f) area=%d pri=%d" % [p.x, p.y, p.z,
			int(a.get("area", -1)), int(a.get("pri", -1))])
	quit()
