extends SceneTree
## How many deck placements survive as the near-duplicate radius grows. The decks are one bridge laid
## as 35.8 m pieces, so the radius that collapses the stack says whether the pile is a duplicate or a
## chain of separate segments.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {
		"block_area": -1, "room_works": false, "dedupe_near": 0.0, "bridge_variant": -1,
	})
	if not bool(r.get("ok", false)):
		print("S build failed: %s" % str(r.get("error", "")))
		quit()
		return
	get_root().add_child(r["root"])
	await process_frame
	await process_frame
	var pts: Array = []
	for mi in r["root"].find_children("*", "MeshInstance3D", true, false):
		var n := mi as Node3D
		var s: Vector3 = (mi as MeshInstance3D).get_aabb().size * n.global_transform.basis.get_scale()
		if absf(s.z - 17.0) > 2.5 or absf(s.x - 35.8) > 3.0:
			continue
		pts.append(n.global_transform.origin)
	print("S decks=%d" % pts.size())
	for t in [3.0, 6.0, 8.0, 12.0, 18.0, 24.0]:
		var keep: Array = []
		for p in pts:
			var dup := false
			for k in keep:
				if Vector2(p.x - k.x, p.z - k.z).length() < t:
					dup = true
					break
			if not dup:
				keep.append(p)
		print("S thr=%.0f keep=%d drop=%d" % [t, keep.size(), pts.size() - keep.size()])
	quit()
