extends SceneTree
## Does the event animation move the bones now that the tracks address `bones/<i>/rotation`?
## Prints how many track paths resolve, the pose of a few bones at three times, and renders the
## three times with the room and its lights.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/pose/"
const TIMES := [2.0, 6.0, 8.0]


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"sound": false, "room": false, "lights": false})
	var rn: Node3D = res["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = null
	for n in rn.find_children("*", "AnimationPlayer", true, false):
		ap = n
		break
	var ca: Animation = ap.get_animation("cuts")
	# how many of the tracks name a property that actually exists
	var hit := 0
	var miss := 0
	var miss_ex := ""
	for i in ca.get_track_count():
		var p: NodePath = ca.track_get_path(i)
		var node: Node = rn.get_node_or_null(NodePath(p.get_concatenated_names()))
		if node == null:
			miss += 1
			if miss_ex == "":
				miss_ex = "%s (no node)" % str(p)
			continue
		var prop := String(p.get_concatenated_subnames())
		if prop == "":
			continue
		if node.get(prop) != null:
			hit += 1
		else:
			miss += 1
			if miss_ex == "":
				miss_ex = "%s (%s)" % [str(p), prop]
	print("P tracks=%d hit=%d miss=%d ex=%s" % [ca.get_track_count(), hit, miss, miss_ex])

	var sk: Skeleton3D = null
	for n in rn.find_children("*", "Skeleton3D", true, false):
		if (n as Skeleton3D).get_bone_count() > 50:
			sk = n
			break
	ap.play("cuts")
	ap.pause()
	for i in 3:
		await process_frame
	for t in TIMES:
		ap.seek(t, true)
		await process_frame
		await process_frame
		print("P t=%.2f b10=%s b30=%s b40=%s root_pos=%s" % [t,
				str(sk.get_bone_pose_rotation(10).get_euler().snapped(Vector3.ONE * 0.01)),
				str(sk.get_bone_pose_rotation(30).get_euler().snapped(Vector3.ONE * 0.01)),
				str(sk.get_bone_pose_rotation(40).get_euler().snapped(Vector3.ONE * 0.01)),
				str(sk.get_bone_pose_position(0).snapped(Vector3.ONE * 0.01))])
		# the room goes in only now, so the pose print above stays cheap
		if rn.get_node_or_null("Room_r100") == null:
			var stage: Dictionary = SL.load_stage(ROOM)
			var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
					"empty_grey": true, "script_models": false, "lights": true, "fog": false,
					"etc": false, "collision": false, "block": -1})
			var room: Node3D = rr["root"]
			room.name = "Room_r100"
			rn.add_child(room)
			for i in 3:
				await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "p_%05.2f.png" % t)
		print("P saved %.2f" % t)
	quit()
