extends SceneTree
## Who is visible when the animation actually plays: every visibility key of Leon and the Ganado, and
## their state after seeking to 2.00, 6.00 and 8.00 s.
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
		if not p.ends_with(":visible") or p.contains("obm"):
			continue
		var s := ""
		for k in range(a.track_get_key_count(i)):
			s += "%.2f:%s " % [a.track_get_key_time(i, k), str(a.track_get_key_value(i, k))]
		print("W %s -> %s" % [p, s])
	var leon := rn.find_child("pl0000", true, false) as Node3D
	var gan := rn.find_child("em1000", true, false) as Node3D
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	for t in [0.0, 2.0, 6.0, 8.0]:
		ap.seek(t, true)
		await process_frame
		await process_frame
		print("W t=%.2f leon=%s gan=%s" % [t, str(leon.is_visible_in_tree()),
				str(gan.is_visible_in_tree())])
	quit(0)
