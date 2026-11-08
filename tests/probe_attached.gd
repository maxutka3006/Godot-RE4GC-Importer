extends SceneTree
## What is actually hung on Leon's rig, and what got skipped.

const EI := preload("res://re4/EvdImporter.gd")


func _initialize() -> void:
	var imp = EI.new()
	var r: Dictionary = imp.build_event_scene("res://../re4data/Evd/r100s03.evd", {"characters": true})
	if not r.get("ok", false):
		print("A fail ", r.get("error", ""))
		quit(1)
		return
	var info: Dictionary = r["info"]
	for pl in info.get("placed", []):
		if String(pl["name"]) != "pl0000":
			continue
		var node: Node3D = r["root"].get_node("Characters/pl0000")
		var names: Array = []
		for c in node.get_children():
			if c is MeshInstance3D:
				names.append("%s%s" % [String(c.name), "" if c.visible else "(hidden)"])
		print("A pl0000: ", ", ".join(names))
	for sk in info.get("skipped", []):
		print("S ", sk)
	quit(0)
