extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"

func _initialize() -> void:
	var imp = EI.new()
	var mdl: Dictionary = imp.read_models(EVD)
	var bins := {}
	for m in mdl.models:
		if m.name != "pl0000":
			continue
		print("M %s mots=%d" % [m.name, (m.mots as Array).size()])
		for e in m.mots:
			var mot = imp._motion({}, null, String(e["bin"]), {})
			if mot == null:
				print("  cut %d bin %s: no motion" % [int(e["cut"]), e["bin"]])
				continue
			var kinds := {}
			for j in mot.joints:
				kinds[int(j.kind)] = kinds.get(int(j.kind), 0) + 1
			print("  cut %d bin %s frames=%d joints=%d kinds=%s" % [int(e["cut"]),
					e["bin"], int(mot.n_frames), mot.joints.size(), kinds])
	quit()
