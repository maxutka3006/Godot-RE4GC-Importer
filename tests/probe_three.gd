extends SceneTree
## The three fixes in one pass: room works off, the bridge variant hidden, and the block triangle
## count against the number the Android port reports for the five original BLK files.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _free_root(r: Dictionary) -> void:
	var n = r.get("root", null)
	if n != null and is_instance_valid(n) and n.get_parent() == null:
		(n as Node).free()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	for v in [-1, 0, 1]:
		var r: Dictionary = RS.build(st, {"block_area": 1, "room_works": false,
				"script_models": false, "etc_models": false, "bridge_variant": v})
		var s: Dictionary = r.stats
		var vis := 0
		var nroot = r.root
		if nroot != null:
			for mi in (nroot as Node).find_children("*", "MeshInstance3D", true, false):
				if (mi as Node).visible:
					vis += 1
		print("B variant=%d placed=%d tris=%d hidden=%d visible=%d err=%d" % [v,
				int(s.placed), int(s.triangles), int(s.get("hidden_works", 0)), vis,
				(s.errors as Array).size()])
		_free_root(r)
	var r2: Dictionary = RS.build(st, {"room_works": false, "script_models": false,
			"etc_models": false})
	print("B all_blocks tris=%d placed=%d meshes=%d" % [int(r2.stats.triangles),
			int(r2.stats.placed), int(r2.stats.meshes)])
	_free_root(r2)
	for b in range(0, 5):
		var r3: Dictionary = RS.build(st, {"block": b, "room_works": false,
				"script_models": false, "etc_models": false})
		print("B block=%d tris=%d placed=%d" % [b, int(r3.stats.triangles), int(r3.stats.placed)])
		_free_root(r3)
	print("B done")
	quit()
