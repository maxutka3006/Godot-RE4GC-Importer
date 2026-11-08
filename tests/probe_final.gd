extends SceneTree
## The rig posed by the event's own tracks, seen through the cut camera at three times, plus one free
## camera looking at the body so the pose itself can be judged.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/final/"
const TIMES := [2.0, 4.8, 8.0]
const ANCHORS := {
	"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
	"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)},
}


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
			"sound": false, "room": false, "lights": false, "anchors": ANCHORS})
	var rn: Node3D = res["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	var room: Node3D = rr["root"]
	room.name = "Room_r100"
	rn.add_child(room)
	var ap: AnimationPlayer = null
	for n in rn.find_children("*", "AnimationPlayer", true, false):
		ap = n
		break
	var sk: Skeleton3D = null
	for n in rn.find_children("*", "Skeleton3D", true, false):
		if (n as Skeleton3D).get_bone_count() > 50:
			sk = n
			break
	var cam: Camera3D = null
	for n in rn.find_children("*", "Camera3D", true, false):
		if String(n.name).begins_with("Camera"):
			cam = n
			break
	ap.play("cuts")
	for i in 6:
		await process_frame
	for t in TIMES:
		ap.seek(t, true)
		await process_frame
		await process_frame
		var body: Vector3 = sk.global_transform * sk.get_bone_global_pose(0).origin
		var head: Vector3 = sk.global_transform * sk.get_bone_global_pose(40).origin
		var scr: Vector2 = cam.unproject_position(head)
		print("F t=%.2f body=%s head=%s screen=%s behind=%s b1=%.0f b10=%.0f" % [t,
				str(body.snapped(Vector3.ONE * 0.01)), str(head.snapped(Vector3.ONE * 0.01)),
				str(scr.snapped(Vector2.ONE)), str(cam.is_position_behind(head)),
				rad_to_deg(sk.get_bone_pose_rotation(1).get_angle()),
				rad_to_deg(sk.get_bone_pose_rotation(10).get_angle())])
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT + "f_%05.2f.png" % t)
		print("F saved %.2f" % t)
	ap.seek(2.0, true)
	await process_frame
	await process_frame
	var body2: Vector3 = sk.global_transform * sk.get_bone_global_pose(0).origin
	var free := Camera3D.new()
	free.name = "FreeCam"
	world.add_child(free)
	free.fov = 40.0
	free.global_position = body2 + Vector3(2.2, 1.7, 2.6)
	free.look_at(body2 + Vector3(0, 1.0, 0), Vector3.UP)
	free.current = true
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + "free_02.00.png")
	print("F saved free")
	quit()
