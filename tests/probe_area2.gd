extends SceneTree
## Per-edge breakdown of the trigger-area test for the start point, so a rejection names the edge
## that rejected instead of just saying -1.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {})
	var blk: Dictionary = RS.blk_areas(stage)
	var boxes: Array = blk.get("boxes", [])
	print("H boxes=%d" % boxes.size())
	var p := Vector3(-99.685, 1.2, -1.343)
	var q := Vector3(p.x * 1000.0, p.y * 1000.0, p.z * 1000.0)
	for k in boxes.size():
		var b: Dictionary = boxes[k]
		var y: float = q.y + 200.0
		var inband: bool = not (y + 100.0 < float(b["floor"]) or y >= float(b["floor"]) + float(b["height"]))
		var pts: Array = b["points"]
		var p0: Vector2 = pts[0]
		var p1: Vector2 = pts[1]
		var p2: Vector2 = pts[2]
		var p3: Vector2 = pts[3]
		var t1: bool = (p3.x - p0.x) * (q.z - p0.y) > (p3.y - p0.y) * (q.x - p0.x)
		var t2: bool = (p1.x - p0.x) * (q.z - p0.y) < (p1.y - p0.y) * (q.x - p0.x)
		var t3: bool = (p3.x - p2.x) * (q.z - p2.y) < (p3.y - p2.y) * (q.x - p2.x)
		var t4: bool = (p1.x - p2.x) * (q.z - p2.y) > (p1.y - p2.y) * (q.x - p2.x)
		print("H box=%d area=%d band=%s t1=%s t2=%s t3=%s t4=%s" % [
			k, int(b["area"]), str(inband), str(t1), str(t2), str(t3), str(t4)])
	var a: Dictionary = RS.blk_area_at(boxes, q)
	print("H result area=%d pri=%d" % [int(a.get("area", -1)), int(a.get("pri", -1))])
	quit()
