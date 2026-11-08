extends SceneTree
## r100 with and without the overlap pass: the same mesh (RID) covering more than 60% of the piece
## already standing is dropped. Checks that the counts move by exactly what the audit predicted.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	for thr in [0.0, 0.6, 0.85]:
		var res: Dictionary = RS.build(st, {"textures": false, "room_works": true,
				"dedupe_overlap": thr})
		if not res.get("ok", false):
			print("D thr=%.2f build failed %s" % [thr, str(res.get("error"))])
			continue
		var root: Node3D = res["root"]
		get_root().add_child(root)
		await process_frame
		var n: int = _count(root)
		print("D thr=%.2f meshes=%d nodes=%d placed=%d deduped=%d err=%d" % [thr, int(res["stats"]["meshes"]),
				n, int(res["stats"]["placed"]), int(res["stats"].get("deduped", 0)),
				(res["stats"]["errors"] as Array).size()])
		root.queue_free()
		await process_frame
	quit()


func _count(n: Node) -> int:
	var c := 0
	for ch in n.get_children():
		if ch is MeshInstance3D and (ch as MeshInstance3D).mesh != null:
			c += 1
		c += _count(ch)
	return c
