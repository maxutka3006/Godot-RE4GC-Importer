extends SceneTree

const EI := preload("res://re4/EvdImporter.gd")
const EXT := preload("res://re4/ExternalBins.gd")

func _initialize() -> void:
	var ei = EI.new()
	var rm: Dictionary = ei.read_models("res://../re4data/Evd/r100s03.evd")
	for m in rm.get("models", []):
		print("MOD ", String(m.get("name", "")), " oya=", String(m.get("oya", "")),
				" parts=", (m.get("parts", []) as Array).size())
		for p in m.get("parts", []):
			var bn := String(p.get("bin", ""))
			var _l := {}
			print("PART ", String(p.get("name", "")), " bin=", bn, " tpl=", String(p.get("tpl", "")))
	quit()
