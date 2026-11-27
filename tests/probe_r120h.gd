extends SceneTree
## The default `bridge_variant` hides the works 23 and 44 in every room. r120 knows nothing about
## r100's bridge sets, so this asks what those two indices hold here.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const PATH := "/home/user/workspace/re4data/St1/r120.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var works: Array = (st.get("common_smd", {}) as Dictionary).get("works", [])
	for idx in [23, 24, 37, 38, 44]:
		if idx >= works.size():
			print("X w%03d past the end (%d)" % [idx, works.size()])
			continue
		var w: Dictionary = works[idx]
		print("X w" + str(idx) + " bin=" + str(int(w["bin"])) + " work_no=" + str(int(w["work_no"]))
				+ " pos=" + str((w["pos"] as Vector3).snapped(Vector3.ONE * 0.1))
				+ " flags=" + str(int(w["flags"])))
	var off: Dictionary = RS.build(st, {"script_models": true, "bridge_variant": 0})
	var on: Dictionary = RS.build(st, {"script_models": true, "bridge_variant": -1})
	print("X hidden default=%d  with -1: %d" % [int(off.stats.get("hidden_works", 0)),
			int(on.stats.get("hidden_works", 0))])
	quit()
