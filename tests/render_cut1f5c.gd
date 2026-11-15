extends SceneTree
## Frame 575 of r120s00 — the 5th frame of the second cut — rendered twice: with the car as the
## importer builds it, and with the body obm1a00 hidden. The second one says whether the slabs that
## fill the frame belong to the body shell or to the panes, without another guess about materials.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const ROOM := "/home/user/workspace/re4data/St1/r120.das"
const OUT := "/home/user/workspace/frames/r120cut1/"
const FOV_SCALE := 0.752
const FPS := 29.97
const FRAME := 575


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


func _shot(cam: Camera3D, name: String) -> void:
	var raw: float = cam.fov
	cam.fov = raw * FOV_SCALE
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("D shot %s fov=%.2f cam=%s" % [name, cam.fov, str(cam.global_position)])


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	_sky(world)

	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "texrender": true, "texrender_cuts": "0,2,6", "sound": false})
	print("D event ok=", ev.get("ok", false))
	var rn: Node3D = ev["root"]
	world.add_child(rn)

	var st = SL.load_stage(ROOM)
	var rr = RS.build(st, {"build_meshes": true, "textures": true,
			"empty_grey": false, "script_models": true, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])

	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	ap.speed_scale = 0.0
	ap.play("cuts")
	ap.seek(float(FRAME) / FPS, true)
	ap.speed_scale = 0.0
	await process_frame

	var body: Node3D = rn.find_child("obm1a00", true, false)
	print("D body found=", body != null)
	await _shot(cam, "cut1_f005_v4")
	if body != null:
		body.visible = false
		await _shot(cam, "cut1_f005_nobody")
	quit()
