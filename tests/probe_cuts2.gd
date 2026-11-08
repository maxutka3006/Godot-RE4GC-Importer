extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.read_cuts("res://../re4data/Evd/r100s03.evd")
	var cuts: Array = ev.get("cuts", [])
	var acc := 0
	for i in cuts.size():
		var c: Dictionary = cuts[i]
		var st := float(acc) / 29.97
		print("CUT %-2d start=%-3d frames=%-3d t=%.2f..%.2f" % [i, acc, int(c.get("frames", 0)), st, st + float(c.get("frames", 0)) / 29.97])
		acc += int(c.get("frames", 0))
	quit()
