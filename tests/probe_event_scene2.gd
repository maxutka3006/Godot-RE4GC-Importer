extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
func _initialize() -> void:
	var imp = EI.new()
	var t0 := Time.get_ticks_msec()
	var res: Dictionary = imp.build_event_scene("res://../re4data/Evd/r100s03.evd", {"characters": true})
	var info: Dictionary = res.get("info", {})
	print("scene ok=", res.get("ok"), " cuts=", info.get("cuts"), " anims=", info.get("animations"),
			" chars=", info.get("characters"), " models=", info.get("character_models"),
			" in ", Time.get_ticks_msec() - t0, " ms")
	var root: Node = res.get("root")
	if root != null:
		print("root children ", root.get_child_count())
		for c in root.get_children():
			print("  ", c.name, " (", c.get_class(), ") children ", c.get_child_count())
	quit()
