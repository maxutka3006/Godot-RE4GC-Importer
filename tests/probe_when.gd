extends SceneTree
## Checks that the SetObjSmd conditions of r100.cpp are actually evaluated now, and how many of
## the seven scripted models survive each room state.

const RS = preload("res://re4/Re4Stage.gd")


func _init() -> void:
	print("W not10 default=%s flag10=%s" % [
			RS._when_ok("not10", {}), RS._when_ok("not10", {"room_flag_10": true})])
	print("W country default=%s on=%s" % [
			RS._when_ok("country", {}), RS._when_ok("country", {"eff_country": true})])
	print("W unknown=%s" % RS._when_ok("nothing", {}))
	var opts_list: Array = [
		{},
		{"room_flag_10": true},
		{"eff_country": true},
	]
	for opt in opts_list:
		var kept: int = 0
		var names: Array = []
		for spec in RS.SCRIPT_MODELS:
			if spec.has("when") and not RS._when_ok(String(spec["when"]), opt):
				continue
			kept += 1
			names.append(String(spec["name"]))
		print("W opts=%s kept=%d of %d %s" % [opt, kept, RS.SCRIPT_MODELS.size(), names])
	quit()
