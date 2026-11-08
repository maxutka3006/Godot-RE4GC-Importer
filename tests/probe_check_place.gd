extends SceneTree
## Does the model matrix put the characters where the game has them? Renders the same moments as
## the game's own frames (0.00, 1.56, 2.00, 3.00, 4.80 s) with the room and LIT light, and prints
## where each character node and its hip bone actually stand at that moment.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/place3/"
const FPS := 29.97
const TIMES := [3.0, 4.17]


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	imp.fps = FPS
	imp.unit_scale = 0.001
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "face_morphs": true,
			"hair": true, "coat": false, "filters": false, "sound": false, "weapon": true,
			"holster": false, "room": false, "lights": false,
			"anchors": EI.event_anchors("r100s03")})
	if not res.get("ok", false):
		print("C fail ", res.get("error", ""))
		return
	var rn: Node3D = res["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	var room: Node3D = rr["root"]
	room.name = "Room_r100"
	rn.add_child(room)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = null
	for n in rn.find_children("*", "Camera3D", true, false):
		if String(n.name).begins_with("Camera"):
			cam = n
			break
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	for t in TIMES:
		ap.seek(float(t), true)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var line: String = "C t=%.2f" % float(t)
		for nm in ["pl0000", "em1000"]:
			var n: Node3D = rn.find_child(nm, true, false)
			if n == null:
				continue
			var sk: Skeleton3D = n.find_child("Skeleton3D", true, false)
			var hip: Vector3 = sk.global_transform * sk.get_bone_global_pose(0).origin
			line += " | %s node=%s yaw=%.1f hip=%s" % [nm, n.position, n.rotation_degrees.y, hip]
		print(line)
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "t%.2f.png" % float(t))
	print("C done")
	quit(0)
