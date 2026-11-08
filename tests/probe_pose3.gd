extends SceneTree
## After the VALUE-track change: do the bone tracks move the pose, and does the body travel with the
## root translation? Renders three times with the room and its own lights.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/pose4/"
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
		cam = n
		break
	var ca: Animation = ap.get_animation("cuts")
	var types := {}
	var miss := 0
	var bone_tracks := 0
	for i in ca.get_track_count():
		var t: int = ca.track_get_type(i)
		types[t] = int(types.get(t, 0)) + 1
		var p: NodePath = ca.track_get_path(i)
		if String(p.get_concatenated_subnames()).begins_with("bones/"):
			bone_tracks += 1
		if rn.get_node_or_null(NodePath(p.get_concatenated_names())) == null:
			miss += 1
	print("Y tracks=%d bone_tracks=%d miss=%d types=%s" % [ca.get_track_count(), bone_tracks,
			miss, str(types)])
	ap.play("cuts")
	for i in 6:
		await process_frame
	for t in TIMES:
		ap.seek(t, true)
		await process_frame
		await process_frame
		var a1: float = rad_to_deg(sk.get_bone_pose_rotation(1).get_angle())
		var a10: float = rad_to_deg(sk.get_bone_pose_rotation(10).get_angle())
		var a30: float = rad_to_deg(sk.get_bone_pose_rotation(30).get_angle())
		var a40: float = rad_to_deg(sk.get_bone_pose_rotation(40).get_angle())
		var body: Vector3 = sk.global_transform * sk.get_bone_global_pose(0).origin
		var scr: Vector2 = cam.unproject_position(body)
		print("Y t=%.2f b1=%.0f b10=%.0f b30=%.0f b40=%.0f body=%s screen=%s behind=%s" % [t,
				a1, a10, a30, a40, str(body.snapped(Vector3.ONE * 0.01)),
				str(scr.snapped(Vector2.ONE)), str(cam.is_position_behind(body))])
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "y_%05.2f.png" % t)
		print("Y saved %.2f" % t)
	quit()
