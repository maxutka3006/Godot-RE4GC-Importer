extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var imp = EI.new()
	var t0 := Time.get_ticks_msec()
	var cr: Dictionary = imp.build_characters("res://../re4data/Evd/r100s03.evd")
	print("build_characters ok=", cr.get("ok"), " built=", cr.get("built"), " models=",
			cr.get("models"), " in ", Time.get_ticks_msec() - t0, " ms")
	for p in cr.get("placed", []):
		print("   ", p)
	for s in cr.get("skipped", []):
		print("   skipped ", s)
	var root: Node = cr.get("root")
	if root != null:
		print("nodes ", root.get_child_count())
		root.free()
	quit()
