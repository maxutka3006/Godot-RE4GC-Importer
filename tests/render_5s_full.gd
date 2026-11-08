extends SceneTree
## Five seconds of r100s03 with the room, both characters and the LIT lights, from the event's own
## cut camera. The anchors have to be passed in: build_event_scene does not fall back to the table
## (without them every model stands at its own pos, which is (0,0,0) — 80 m off frame).
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/full6/"
const NF := 150
const FPS := 29.97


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
	var anchors: Dictionary = EI.event_anchors("r100s03")
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "face_morphs": true,
			"hair": true, "coat": false, "filters": false, "sound": false, "weapon": true,
			"holster": false, "room": false, "lights": false, "anchors": anchors})
	if not res.get("ok", false):
		print("A fail ", res.get("error", ""))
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
	var skel: Skeleton3D = null
	for c in rn.find_children("*", "Skeleton3D", true, false):
		if (c as Skeleton3D).get_bone_count() > 100:
			skel = c
	var cam: Camera3D = null
	for n in rn.find_children("*", "Camera3D", true, false):
		if String(n.name).begins_with("Camera"):
			cam = n
			break
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	for f in NF:
		var t: float = float(f) / FPS
		ap.seek(t, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		if f == 60 and skel != null:
			var g: Vector3 = skel.global_transform * skel.get_bone_global_pose(0).origin
			print("A diag t=2.00 pl=", g, " cam=", cam.global_position,
					" behind=", cam.is_position_behind(g))
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "r%04d.png" % f)
		if f % 25 == 0:
			print("A f=", f, " t=%.3f" % t)
	print("A done ", NF)
	quit(0)
