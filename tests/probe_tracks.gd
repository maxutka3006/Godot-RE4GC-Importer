extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"

func _initialize() -> void:
	var imp = EI.new()
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true})
	var rt: Node3D = res["root"]
	var ap: AnimationPlayer = rt.find_child("AnimationPlayer", true, false)
	var a: Animation = ap.get_animation("cuts")
	print("E tracks=%d len=%.2f" % [a.get_track_count(), a.length])
	var by_path := {}
	for i in a.get_track_count():
		var p := String(a.track_get_path(i))
		by_path[p] = by_path.get(p, 0) + 1
	for p in by_path:
		if not String(p).contains("position"):
			continue
		print("P %s  x%d" % [p, by_path[p]])
	quit()
