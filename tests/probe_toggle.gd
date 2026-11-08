extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	for want in [true, false]:
		var res: Dictionary = RS.build(st, {"script_models": want})
		var s: Dictionary = res.stats
		print("TOGGLE script_models=%s ok=%s script=%d script_tris=%d room_tris=%d errs=%d" % [
				str(want), str(res.ok), int(s.script_models), int(s.script_tris),
				int(s.triangles), (s.errors as Array).size()])
		var found := 0
		for n in (res.root as Node3D).find_children("*", "MeshInstance3D", true, false):
			if String(n.name).begins_with("sm_"):
				found += 1
		print("TOGGLE nodes sm_*=%d" % found)
		(res.root as Node3D).free()
	quit()
