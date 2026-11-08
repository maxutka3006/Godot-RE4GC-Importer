extends SceneTree
## Does the signature dedupe catch the bridge, and what is left of it: the same room built with the
## pass off and on, counting instances of the 35.8 x 4.4 x 17.0 deck whatever bin it came from.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	for thr in [0.0, 0.6, 0.85]:
		var res: Dictionary = RS.build(st, {"block_area": 1, "textures": false,
			"sat_ground": true, "room_works": true, "dedupe_overlap": thr})
		if not res.get("ok", false):
			print("E thr=%.2f build failed %s" % [thr, str(res.get("error"))])
			continue
		var root: Node3D = res.get("root")
		var nodes: int = 0
		var bridge: int = 0
		for c in root.find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if mi.mesh == null:
				continue
			nodes += 1
			var a: AABB = mi.mesh.get_aabb()
			if absf(a.size.x - 35.8) < 0.4 and absf(a.size.z - 17.0) < 0.4:
				bridge += 1
		print("E thr=%.2f nodes=%d deduped=%d deck=%d meshes=%d err=%d" % [thr, nodes,
			int(res["stats"]["deduped"]), bridge, int(res["stats"]["meshes"]),
			(res["stats"]["errors"] as Array).size()])
		root.free()
	quit()
