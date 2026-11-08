extends SceneTree
## Five seconds of cut 0: room r100, the event's characters and the cutscene sound.
## The event's motion carries absolute world millimetres in its root joint, so the character
## nodes stay at the origin and the animation itself puts them in the village.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const WAV := "res://audio/bio4evt_002.wav"
const OUT := "/home/user/workspace/frames/cutav/"


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(960, 540)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var aplayer := AudioStreamPlayer.new()
	aplayer.stream = load(WAV)
	aplayer.name = "CutsceneSound"
	rn.add_child(aplayer)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	ap.play("cuts")
	ap.seek(0.0, true)
	for i in 4:
		await process_frame
	var holder: Node = rn.find_child("Characters", true, false)
	var leon: Node3D = holder.get_node_or_null("pl0000")
	var em: Node3D = holder.get_node_or_null("em1000")
	print("A cam=%s" % str(cam.global_position))
	if leon != null:
		var sk: Node = leon.find_child("Skeleton3D", true, false)
		var b0: Vector3 = sk.global_transform * sk.get_bone_pose_position(0) if sk != null else Vector3.ZERO
		print("A leon node=%s bone0_world=%s" % [str(leon.global_position), str(b0)])
	if em != null:
		var sk2: Node = em.find_child("Skeleton3D", true, false)
		var b1: Vector3 = sk2.global_transform * sk2.get_bone_pose_position(0) if sk2 != null else Vector3.ZERO
		print("A em node=%s bone0_world=%s" % [str(em.global_position), str(b1)])
	aplayer.play()
	var n := 300
	for f in n:
		ap.seek(float(f) / 30.0, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "f%04d.png" % f)
	print("A frames=%d" % n)
	quit()
