extends SceneTree
## The first 15 s of r120s00 with the room actually built: the .das carries one SMD entry with
## 241 works, which the stage only picks up with `script_models` on. Fade in from black, the
## window mirror of cut 0 and a ProceduralSky behind it all.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const ROOM := "/home/user/workspace/re4data/St1/r120.das"
const OUT := "/home/user/workspace/frames/r120s00b/"
const FOV_SCALE := 0.752
const SHOTS := [1.0, 3.0, 5.0, 6.6, 8.0, 10.0, 12.0, 14.0]


func _initialize() -> void:
	_go()


func _sky(world: Node3D) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.33, 0.43, 0.60)
	psm.sky_horizon_color = Color(0.70, 0.73, 0.76)
	psm.ground_horizon_color = Color(0.55, 0.54, 0.50)
	psm.ground_bottom_color = Color(0.16, 0.15, 0.14)
	sky.sky_material = psm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	world.add_child(we)


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	_sky(world)

	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": true, "fade_in_start": 4.0, "fade_time": 2.0,
			"texrender": true, "texrender_cuts": "0,2,6", "sound": false})
	print("C event ok=", ev.get("ok", false), " info=", ev.get("info", {}))
	for e in imp.errors:
		print("C err ", e)
	var rn: Node3D = ev["root"]
	world.add_child(rn)

	var st = SL.load_stage(ROOM)
	var rr = RS.build(st, {"build_meshes": true, "textures": true,
			"empty_grey": false, "script_models": true, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	print("C room stats=", rr.get("stats", {}))
	rn.add_child(rr["root"])

	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	print("C ap=", ap != null, " cam=", cam != null)
	ap.speed_scale = 0.0
	for t in SHOTS:
		ap.play("cuts")
		ap.seek(t, true)
		ap.speed_scale = 0.0
		await process_frame
		cam.fov = cam.fov * FOV_SCALE
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var name := "r120s00b_t%05.2f.png" % float(t)
		img.save_png(OUT + name)
		print("C shot ", name, " fov=", cam.fov)
	quit()
