extends SceneTree
## Counters after the duplicate passes: how many placements survive, how many are hidden as the
## other bridge variant, how many are dropped as stacked copies, and how many of the 38 deck
## placements stay visible.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"block_area": -1, "room_works": false})
	if not bool(r.get("ok", false)):
		print("V build failed: %s" % str(r.get("error", "")))
		quit()
		return
	var st: Dictionary = r["stats"]
	print("V placed=%d hidden=%d deduped=%d near=%d meshes=%d" % [
		int(st.get("placed", 0)), int(st.get("hidden_works", 0)), int(st.get("deduped", 0)),
		int(st.get("deduped_near", 0)), int(st.get("meshes", 0))])
	get_root().add_child(r["root"])
	await process_frame
	await process_frame
	var all := 0
	var vis := 0
	for mi in r["root"].find_children("*", "MeshInstance3D", true, false):
		var s: Vector3 = (mi as MeshInstance3D).get_aabb().size * (mi as Node3D).global_transform.basis.get_scale()
		if absf(s.z - 17.0) > 2.5 or absf(s.x - 35.8) > 3.0:
			continue
		all += 1
		if (mi as Node3D).visible:
			vis += 1
	print("V decks all=%d visible=%d" % [all, vis])
	quit()
