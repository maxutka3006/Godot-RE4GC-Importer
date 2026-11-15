extends SceneTree
## The first 15 s of r120s00: the car with Leon, the fade in from black (r120.cpp holds black to
## frame 120 and ramps for 60 frames) and the window mirror of cut 0.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const ROOM := "/home/user/workspace/re4data/St1/r120.das"
const OUT := "/home/user/workspace/frames/r120s00/"
const FOV_SCALE := 0.752
const SHOTS := [1.0, 5.0, 6.6, 10.0]


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": true, "fade_in_start": 4.0, "fade_time": 2.0,
			"texrender": true, "texrender_cuts": "0,2,6", "sound": false})
	print("C event ok=", ev.get("ok", false), " info=", ev.get("info", {}))
	for e in imp.errors:
		print("C err ", e)
	for w in imp.warnings:
		print("C warn ", w)
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	print("C room meshes=", rr.get("meshes", 0), " tris=", rr.get("tris", 0))
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	ap.speed_scale = 0.0
	ap.play("cuts")
	ap.seek(0.0, true)
	await process_frame
	var base := cam.fov
	var anim: Animation = ap.get_animation("cuts")
	for i in anim.get_track_count():
		if str(anim.track_get_path(i)).ends_with("fov"):
			anim.track_set_enabled(i, false)
	cam.fov = base * FOV_SCALE
	for t in SHOTS:
		ap.seek(float(t), true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		var nm := "%s_t%05.2f.png" % ["r120s00", float(t)]
		img.save_png(OUT + nm)
		print("C shot t=%.2f cam=%s fov=%.2f saved=%s" % [float(t), str(cam.global_position), cam.fov, nm])
	quit()
