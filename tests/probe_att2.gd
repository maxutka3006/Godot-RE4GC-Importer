extends SceneTree

func _initialize() -> void:
	var EI = preload("res://re4/EvdImporter.gd")
	var imp = EI.new()
	var r: Dictionary = imp.build_event_scene("res://../re4data/Evd/r100s03.evd",
			{"characters": true, "face_morphs": true})
	var root: Node3D = r["root"]
	for c in root.get_node("Characters").get_children():
		var names: Array = []
		for m in c.get_children():
			if m is MeshInstance3D:
				names.append("%s(%s surf=%d)" % [m.name, "vis" if m.visible else "HID", (m.mesh as ArrayMesh).get_surface_count()])
		print("A ", c.name, ": ", ", ".join(names))
	quit()
