extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var imp = EI.new()
	var t0 := Time.get_ticks_msec()
	var rm: Dictionary = imp.read_models("res://../re4data/Evd/r100s03.evd")
	print("read_models ok=", rm.get("ok"), " models=", (rm.get("models", []) as Array).size(),
			" in ", Time.get_ticks_msec() - t0, " ms")
	for m in rm.get("models", []):
		print("  %s bin %s tpl %s mot %s pos %s rot %s parts %d" % [m["name"], m["bin"],
				m["tpl"], m["mot"], m["pos"], m["rot"], (m["parts"] as Array).size()])
	quit()
