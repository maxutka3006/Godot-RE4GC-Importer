extends SceneTree
## Every visibility key the whole-event animation writes for the Ganado.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "room": ""})
	var rn: Node3D = ev["root"]
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var a: Animation = ap.get_animation("cuts")
	print("V tracks=%d len=%.2f" % [a.get_track_count(), a.length])
	for ti in a.get_track_count():
		var p := String(a.track_get_path(ti))
		if p.find("em1000") < 0 or p.find("visible") < 0:
			continue
		var s := p + " keys:"
		for k in a.track_get_key_count(ti):
			s += " %.3f=%s" % [a.track_get_key_time(ti, k), str(a.track_get_key_value(ti, k))]
		print("V " + s)
	quit()
