extends SceneTree
## The bridge pick must still hold for the room it was written for.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

func _initialize() -> void:
	for room in ["r100", "r120"]:
		var st: Dictionary = SL.load_stage("/home/user/workspace/re4data/St1/" + room + ".das")
		var r: Dictionary = RS.build(st, {"script_models": false, "build_meshes": false})
		print("V " + room + " hidden=" + str(int(r.stats.get("hidden_works", 0)))
				+ " records=" + str(int(r.stats.get("records", 0))))
	quit()
