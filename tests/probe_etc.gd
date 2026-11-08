extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

func _initialize() -> void:
	var das := "/home/user/workspace/re4data/St1/r100.das"
	var st: Dictionary = SL.load_stage(das)
	if not st.get("ok", false):
		print("ETC stage failed ", st.get("error", ""))
		quit()
		return
	for mode in [false, true]:
		var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": true, "etc": mode})
		var root: Node3D = res.get("root")
		var found := 0
		if root != null:
			for ch in root.get_children():
				if str(ch.name) == "EtcModels":
					found = ch.get_child_count()
		print("ETC mode=%s ok=%s etc=%d emi=%d nodes_in_etc=%d tris=%d errs=%d" % [mode,
			res.get("ok", false), int(res.stats.get("etc_models", 0)),
			int(res.stats.get("emi_routes", 0)), found, int(res.stats.get("triangles", 0)),
			res.stats.errors.size()])
		if root != null:
			root.queue_free()
	quit()
