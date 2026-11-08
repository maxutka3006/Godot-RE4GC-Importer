extends SceneTree
## The hair gravity option has to reach the solver: build with 0.42 and read it back.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	for g in [0.42, 0.15]:
		var imp = EI.new()
		var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "room": "",
				"hair_gravity": g})
		var rn: Node3D = ev["root"]
		var found := 0
		var got := -1.0
		for n in rn.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).find("Re4Hair") >= 0:
				found += 1
				got = float(n.get("gravity_scale"))
		print("P asked=%.2f found=%d got=%.2f" % [g, found, got])
		rn.queue_free()
	quit()
