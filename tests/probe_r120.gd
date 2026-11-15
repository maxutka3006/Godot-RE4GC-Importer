extends SceneTree
## Cuts and models of the r120 events.

const EV = preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var ev = EV.new()
	for p in ["/home/user/workspace/re4data/Evd/r120s00.evd", "/home/user/workspace/re4data/Evd/r120s01.evd"]:
		var c: Dictionary = ev.read_cuts(p)
		print("R ", p.get_file(), " ok=", c.get("ok", false), " err=", c.get("error", ""))
		var acc := 0.0
		for i in c.get("cuts", []).size():
			var cu: Dictionary = c.cuts[i]
			var fr := int(cu.get("frames", 0))
			print("R   cut %02d %-6s %-24s frames=%4d start=%7.3f dur=%6.3f" % [i, String(cu.get("kind", "")),
					String(cu.get("name", "")), fr, acc, float(fr) / 30.0])
			acc += float(fr) / 30.0
		print("R   total %.3f s cuts=%d" % [acc, c.get("cuts", []).size()])
		var m: Dictionary = ev.read_models(p)
		var names: Array = []
		for mm in m.get("models", []):
			names.append(String(mm.name))
		print("R   models(", m.get("models", []).size(), "): ", ", ".join(names))
	quit()
