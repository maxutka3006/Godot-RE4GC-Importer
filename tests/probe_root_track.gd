extends SceneTree
## The root motion track of a character: are its values in millimetres while the node lives in
## metres? Prints the first keys and where the node actually stands after a seek.
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(320, 200)
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"sound": false, "hair": false, "coat": false, "face_morphs": false,
			"anchors": {"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
				"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}})
	var rn: Node3D = res["root"]
	root.add_child(rn)
	var ap: AnimationPlayer = res["player"]
	var a: Animation = ap.get_animation("cuts")
	for i in range(a.get_track_count()):
		var p := str(a.track_get_path(i))
		if not (p.ends_with(":position") or p.ends_with(":rotation")):
			continue
		if not (p.begins_with("Characters/pl0000") or p.begins_with("Characters/em1000")):
			continue
		var s := ""
		for k in range(mini(a.track_get_key_count(i), 4)):
			s += "%.2fs=%s " % [a.track_get_key_time(i, k), str(a.track_get_key_value(i, k))]
		print("P %s type=%d -> %s" % [p, a.track_get_type(i), s])
	var leon := rn.find_child("pl0000", true, false) as Node3D
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	print("P before seek leon=%s" % str(leon.global_position))
	for t in [0.5, 2.0, 6.0]:
		ap.seek(t, true)
		await process_frame
		await process_frame
		print("P t=%.2f leon=%s" % [t, str(leon.global_position)])
	quit(0)
