extends SceneTree
## The very first frame of r100s03: the player is stopped at t=0, the fov track is switched off
## after the seek reads it, and the console framing (x0.752) is applied by hand, so the shot can
## be compared with the reference capture.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/s03c/"
const FOV_SCALE := 0.752


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	ap.speed_scale = 0.0
	ap.play("cuts")
	ap.seek(0.0, true)
	await process_frame
	var base := cam.fov
	# The player rewrites the camera fov on every frame it applies, so the track has to go before
	# the console factor can stay on the node.
	var anim: Animation = ap.get_animation("cuts")
	for i in anim.get_track_count():
		if str(anim.track_get_path(i)).ends_with("fov"):
			anim.track_set_enabled(i, false)
			print("C fov track %d off" % i)
	cam.fov = base * FOV_SCALE
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + "f0000.png")
	print("C shot cam=%s fov=%.3f->%.3f" % [str(cam.global_position), base, cam.fov])
	quit()
