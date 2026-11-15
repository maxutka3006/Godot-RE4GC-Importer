extends SceneTree
## Every key the car's own position track carries around the cut 0 / cut 1 seam, with hold_cuts on.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"


func _initialize() -> void:
	await _go()


func _go() -> void:
	root.size = Vector2i(320, 180)
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "texrender": false, "sound": false, "hold_cuts": true})
	var rn: Node3D = ev["root"]
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var anim: Animation = ap.get_animation("cuts")
	print("P3 tracks=", anim.get_track_count())
	for tk in anim.get_track_count():
		var p := String(anim.track_get_path(tk))
		if not p.contains("obm1a00"):
			continue
		var n: int = anim.track_get_key_count(tk)
		print("P3 trk ", p, " type=", anim.track_get_type(tk), " keys=", n)
		if not p.ends_with(":position"):
			continue
		for k in n:
			var t: float = anim.track_get_key_time(tk, k)
			if t > 18.95 and t < 19.06:
				print("P3   k t=%.5f v=%s" % [t, str(anim.track_get_key_value(tk, k))])
	print("P3 done")
	quit()
