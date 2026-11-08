extends SceneTree
## The track paths resolve now, but the bones stand still. Are the keys themselves identity?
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
			"sound": false, "room": false, "lights": false})
	var rn: Node3D = res["root"]
	root.add_child(rn)
	var ap: AnimationPlayer = null
	for n in rn.find_children("*", "AnimationPlayer", true, false):
		ap = n
		break
	print("K root_node=%s parent=%s" % [str(ap.root_node), str(ap.get_parent().name)])
	var ca: Animation = ap.get_animation("cuts")
	var shown := 0
	var nz := 0
	var ident := 0
	for i in ca.get_track_count():
		if ca.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		if not str(ca.track_get_path(i)).contains("pl0000"):
			continue
		var q0: Quaternion = ca.rotation_track_interpolate(i, 2.0)
		if absf(q0.get_angle()) > 0.01:
			nz += 1
		else:
			ident += 1
		if shown < 4:
			shown += 1
			var q1: Quaternion = ca.rotation_track_interpolate(i, 8.0)
			print("K %s ang2=%.1f ang8=%.1f keys=%d" % [str(ca.track_get_path(i)),
					rad_to_deg(q0.get_angle()), rad_to_deg(q1.get_angle()),
					ca.track_get_key_count(i)])
	print("K leon_rot nonidentity=%d identity=%d" % [nz, ident])
	quit()
