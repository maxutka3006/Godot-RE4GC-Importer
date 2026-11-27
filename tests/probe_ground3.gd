extends SceneTree
## Where the placement is lost: the records the DAS branch walks against the transform the mesh
## ends up with.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const PATH := "/home/user/workspace/re4data/St1/r120.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var sms: Array = RS._das_smds(st)
	print("Q das_smds=%d" % sms.size())
	for sm in sms:
		var ws: Array = (sm["smd"] as Dictionary).get("works", [])
		print("Q sm index=%d works=%d bins=%d" % [int(sm["index"]), ws.size(),
				(sm["bins"] as Dictionary).size()])
		for i in mini(4, ws.size()):
			var w: Dictionary = ws[i]
			var t: Transform3D = SL.record_transform(w, SL.MM_PER_METER, false)
			print("Q  w%03d pos=%s origin=%s" % [int(w["index"]),
					str((w["pos"] as Vector3).snapped(Vector3.ONE * 0.1)),
					str(t.origin.snapped(Vector3.ONE * 0.1))])
	var r: Dictionary = RS.build(st, {"script_models": false})
	var root: Node3D = r["root"]
	var found: int = 0
	for n in root.get_children():
		for c in n.get_children():
			if c is MeshInstance3D:
				var mi: MeshInstance3D = c
				print("Q built " + str(mi.name) + " under " + str(n.name)
						+ " local=" + str(mi.position.snapped(Vector3.ONE * 0.1))
						+ " global=" + str(mi.global_transform.origin.snapped(Vector3.ONE * 0.1)))
				found += 1
			if found >= 6:
				break
		if found >= 6:
			break
	quit()
