extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const FLT = preload("res://re4/Re4Filter.gd")
const EVD = "/home/user/workspace/re4data/Evd/r100s03.evd"

func _initialize() -> void:
	var imp = EI.new()
	var r: Dictionary = imp.read_cuts(EVD)
	if not r.get("ok", false):
		print("F FAIL ", r)
		return
	var bins: Dictionary = r.get("bins", {})
	var fps := 29.97
	var ci := 0
	for c in r.cuts:
		var lit: String = String(c.get("lit", ""))
		var t: float = float(c.start) / fps
		if lit == "" or not bins.has(lit):
			print("F cut=%02d t=%.3f lit=%s MISSING" % [ci, t, lit])
			ci += 1
			continue
		var f: Dictionary = FLT.focus_of_lit(bins[lit])
		var a: CameraAttributesPractical = FLT.attributes_of(f)
		print("F cut=%02d t=%.3f lit=%s z=%d m=%.2f lvl=%d mode=%d flag=%d tune=%d near=%.2f/%.2f far=%.2f/%.2f amt=%.2f" % [
			ci, t, lit.get_file(), int(f.get("z", 0)), float(f.get("metres", 0.0)),
			int(f.get("level", 0)), int(f.get("mode", 1)), int(f.get("flag", 0)),
			int(f.get("tune_on", 0)),
			a.dof_blur_near_distance, a.dof_blur_near_transition,
			a.dof_blur_far_distance, a.dof_blur_far_transition, a.dof_blur_amount])
		ci += 1
	print("F done cuts=%d" % ci)
