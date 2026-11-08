extends SceneTree
## Builds r101 with and without the ETC models and reports how many ETS records turn into nodes.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	var stage: Dictionary = SL.load_stage(PATH)
	print("E stage ok=", stage.get("ok"), " err=", stage.get("error", ""))
	for on in [false, true]:
		var r: Dictionary = RS.build(stage, {"etc_models": on})
		var s: Dictionary = r.get("stats", {})
		print("E etc=%s ok=%s models=%d tris=%d skipped=%d no_tpl=%d errors=%d" % [
			str(on), str(r.get("ok")), int(s.get("etc_models", 0)), int(s.get("etc_tris", 0)),
			int(s.get("etc_skipped", 0)), int(s.get("etc_no_tpl", 0)), (s.get("errors", []) as Array).size()])
		if on:
			var root: Node3D = r.get("root")
			var node: Node = root.get_node_or_null("EtcModels")
			if node != null:
				var names: Array = []
				for c in node.get_children():
					names.append(String(c.name))
				print("E nodes=", names.size(), " ", str(names))
			for e in (s.get("errors", []) as Array).slice(0, 5):
				print("E err ", e)
			if root != null:
				root.free()
	quit()
