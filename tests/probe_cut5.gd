extends SceneTree
## Same assembly as the plugin, but the camera time comes from the cut list: it prints where every
## cut starts, then renders three moments of the fifth cut so it can be put beside the game frame.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/cut5/"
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
	var names: Array = []
	for a in ap.get_animation_list():
		if String(a).begins_with("cut"):
			names.append(String(a))
	names.sort()
	var t0 := 0.0
	var starts := {}
	for nm in names:
		var ln: float = ap.get_animation(nm).length
		starts[nm] = t0
		print("T %s start=%.3f len=%.3f" % [nm, t0, ln])
		t0 += ln
	print("T total=%.3f" % t0)
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	var c5: String = names[4]
	var s5: float = starts[c5]
	var l5: float = ap.get_animation(c5).length
	for frac in [0.15, 0.5, 0.85]:
		var t: float = s5 + l5 * float(frac)
		ap.seek(t, true)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var line: String = "C t=%.3f" % t
		for nm in ["pl0000", "em1000"]:
			var n: Node3D = rn.find_child(nm, true, false)
			if n == null:
				continue
			var sk: Skeleton3D = n.find_child("Skeleton3D", true, false)
			var hip: Vector3 = sk.global_transform * sk.get_bone_global_pose(0).origin
			line += " | %s node=%s yaw=%.1f hip=%s vis=%s" % [nm, n.position,
					n.rotation_degrees.y, hip, n.visible]
		if cam != null:
			line += " | cam=%s" % cam.global_position
		print(line)
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "t%.3f.png" % t)
	print("C done")
	quit(0)
