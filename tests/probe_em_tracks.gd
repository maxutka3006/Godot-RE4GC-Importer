extends SceneTree
## How many animation tracks the build writes for the Ganado and for Leon, and which node paths.
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "face_morphs": false,
			"hair": false, "coat": false, "filters": false, "sound": false, "weapon": false,
			"holster": false, "room": false, "lights": false,
			"anchors": EI.event_anchors("r100s03")})
	if not res.get("ok", false):
		print("K fail ", res.get("error", ""))
		return
	var rn: Node3D = res["root"]
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	for an in ap.get_animation_list():
		var a: Animation = ap.get_animation(an)
		var pl := 0
		var em := 0
		var other := 0
		for i in a.get_track_count():
			var p := String(a.track_get_path(i))
			if p.begins_with("Characters/pl0000"):
				pl += 1
			elif p.begins_with("Characters/em1000"):
				em += 1
			else:
				other += 1
		print("K %s tracks=%d pl=%d em=%d other=%d" % [an, a.get_track_count(), pl, em, other])
		if String(an).begins_with("cut03"):
			for i in a.get_track_count():
				var p2 := String(a.track_get_path(i))
				if not p2.begins_with("Characters/em1000"):
					continue
				var v = a.track_get_key_value(i, 0)
				print("P ", p2, " type=", a.track_get_type(i), " n=", a.track_get_key_count(i), " v0=", v)
	print("K done")
	quit()
