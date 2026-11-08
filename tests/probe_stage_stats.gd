extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

func _initialize() -> void:
	for grey in [true, false]:
		var st: Dictionary = SL.load_stage("res://../re4data/St1/r100.das", {})
		var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": grey})
		var s: Dictionary = res["stats"]
		print("GREY=%s placed=%d tris=%d untextured=%d empty_tex=%d tex_max=%d" % [
				str(grey), int(s.get("placed", 0)), int(s.get("triangles", 0)),
				int(s.get("untextured", 0)), int(s.get("empty_tex", 0)), int(s.get("tex_max", 0))])
		res["root"].free()
	quit()
