@tool
extends SceneTree

func _initialize() -> void:
	var EI := preload("res://re4/EvdImporter.gd")
	var ei = EI.new()
	var r: Dictionary = ei.build_event_scene("res://../re4data/Evd/r100s03.evd",
			{"characters": true, "face_morphs": true})
	var chars: Array = r.get("characters", [])
	print("E ok=", r.get("ok"), " cuts=", (r.get("cuts", []) as Array).size(),
			" chars=", chars.size(), " err=", r.get("error", ""))
	for c in chars:
		print("E c ", c.get("name", "?"), " ok=", c.get("ok"), " surf=", c.get("surfaces"),
				" bones=", c.get("bones"), " err=", c.get("error", ""))
	quit()
