@tool
extends SceneTree

func _initialize() -> void:
	var EI := preload("res://re4/EvdImporter.gd")
	var imp = EI.new()
	var r: Dictionary = imp.build_event_scene("res://../re4data/Evd/r100s03.evd",
			{"characters": true, "face_morphs": true})
	if not r.get("ok", false):
		print("E FAIL ", r.get("error", ""))
		quit()
		return
	var info: Dictionary = r["info"]
	print("E scene cuts=%d chars=%d models=%d" % [int(info["cuts"]),
			int(info["characters"]), int(info["character_models"])])
	for pl in info.get("placed", []):
		print("E  %-8s attached=%-2d bones=%-3d parts=%d" % [String(pl["name"]),
				int(pl.get("attached", 0)), int(pl["bones"]), int(pl["parts"])])
	for sk in info.get("skipped", []):
		print("E  skip: ", sk)
	quit()
