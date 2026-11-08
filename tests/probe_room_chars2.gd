extends SceneTree
## Same assembly as the plugin, but the frame is taken after RenderingServer.frame_post_draw — the
## working 5-second renderer waits for that, and grabbing right after process_frame can hand back
## the first drawn frame, which still shows the bind pose.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/rc2/"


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
	var opts := {"characters": true, "face_morphs": false, "hair": true, "coat": false,
			"filters": false, "sound": false, "weapon": true, "holster": false,
			"anchors": {
				"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
				"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}}
	var ev: Dictionary = imp.build_event_scene(EVD, opts)
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var skel: Skeleton3D = null
	for c in rn.find_children("*", "Skeleton3D", true, false):
		if (c as Skeleton3D).get_bone_count() > 100:
			skel = c
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	for t in [2.0, 6.0, 8.0]:
		ap.seek(t, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var pose: Quaternion = skel.get_bone_pose_rotation(40)
		var g: Vector3 = skel.get_bone_global_pose(40).origin
		print("K t=%.2f pos=%.3f bone40=%.2f deg global=%s" % [t, ap.current_animation_position,
				rad_to_deg(pose.get_angle()), str(g)])
		root.get_texture().get_image().save_png(OUT + "p%05d.png" % int(t * 100))
	quit(0)
