extends SceneTree
## The bridge deck lives in four separate bins, so the signature key is what should catch it: one
## build with the pass on, counting deck copies and the signature groups they fall into.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"block_area": 1, "textures": false,
		"sat_ground": true, "room_works": true, "dedupe_overlap": 0.6})
	if not res.get("ok", false):
		print("E build failed %s" % str(res.get("error")))
		quit()
		return
	var root: Node3D = res.get("root")
	var nodes: int = 0
	var deck: int = 0
	var sigs: Dictionary = {}
	for c in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		nodes += 1
		var a: AABB = mi.mesh.get_aabb()
		if absf(a.size.x - 35.8) < 0.4 and absf(a.size.z - 17.0) < 0.4:
			deck += 1
			var s: String = RS._mesh_signature(mi.mesh)
			sigs[s] = int(sigs.get(s, 0)) + 1
	print("E nodes=%d deduped=%d deck=%d deck_sigs=%d meshes=%d err=%d" % [nodes,
		int(res["stats"]["deduped"]), deck, sigs.size(), int(res["stats"]["meshes"]),
		(res["stats"]["errors"] as Array).size()])
	for k in sigs.keys():
		print("E sig %s -> %d" % [str(k), int(sigs[k])])
	root.free()
	quit()
