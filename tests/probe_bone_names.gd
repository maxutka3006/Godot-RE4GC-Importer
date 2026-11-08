extends SceneTree
## The tracks write "Skeleton3D:parts_NNN", but the pose never changes with time. Are the bones
## actually named like that, and does the property the track addresses exist?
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
	var skel: Skeleton3D = null
	for c in rn.find_children("*", "Skeleton3D", true, false):
		if (c as Skeleton3D).get_bone_count() > 100:
			skel = c
	print("B bones=%d" % skel.get_bone_count())
	for i in [0, 1, 2, 40, 64, 65, 118]:
		print("B bone[%d]=%s" % [i, skel.get_bone_name(i)])
	print("B prop_parts_000=%s parts_040=%s" % [str(skel.get("parts_000")), str(skel.get("parts_040"))])
	var ap: AnimationPlayer = res["player"]
	var a: Animation = ap.get_animation("cuts")
	var hit := 0
	var miss := 0
	for i in range(mini(a.get_track_count(), 400)):
		var p := a.track_get_path(i)
		if not str(p).contains("Skeleton3D") or str(p).contains("wep"):
			continue
		var prop := str(p.get_concatenated_subnames())
		if skel.get(prop) == null:
			miss += 1
		else:
			hit += 1
	print("B anim_props hit=%d miss=%d" % [hit, miss])
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	var q0: Quaternion = skel.get_bone_pose_rotation(40)
	ap.seek(8.0, true)
	await process_frame
	var q1: Quaternion = skel.get_bone_pose_rotation(40)
	print("B bone40 t0=%.2f t8=%.2f" % [rad_to_deg(q0.get_angle()), rad_to_deg(q1.get_angle())])
	quit(0)
