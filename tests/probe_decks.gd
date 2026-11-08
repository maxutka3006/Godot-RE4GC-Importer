extends SceneTree
## Which works place the 35.8 x 4.4 x 17 deck art, and where. The room draws one bridge in the game,
## the archive holds many placements of the same mesh, so the block and the work number of each copy
## are what tell a real segment from a stacked duplicate.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"block_area": -1, "room_works": false})
	if not bool(r.get("ok", false)):
		print("K build failed: %s" % str(r.get("error", "")))
		quit()
		return
	get_root().add_child(r["root"])
	await process_frame
	await process_frame
	var n := 0
	for mi in r["root"].find_children("*", "MeshInstance3D", true, false):
		var box: AABB = (mi as MeshInstance3D).get_aabb()
		var s: Vector3 = box.size * (mi as Node3D).global_transform.basis.get_scale()
		if absf(s.z - 17.0) > 2.5 or absf(s.x - 35.8) > 3.0:
			continue
		var blk := "?"
		var p: Node = (mi as Node).get_parent()
		while p != null and p != r["root"]:
			if String(p.name).begins_with("Block"):
				blk = String(p.name)
			p = p.get_parent()
		var xf: Transform3D = (mi as Node3D).global_transform
		var yaw := rad_to_deg(xf.basis.get_euler().y)
		print("K %s/%s pos=(%.1f,%.1f,%.1f) yaw=%.1f size=(%.1f,%.1f,%.1f)" % [
			blk, String((mi as Node).name), xf.origin.x, xf.origin.y, xf.origin.z, yaw, s.x, s.y, s.z])
		n += 1
	print("K done n=%d" % n)
	quit()
