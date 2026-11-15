extends SceneTree
## Four shots of frame 575: as built, and with one candidate surface of obm1a00 hidden at a time.
## The one whose removal takes the quilted panel away is the one the reader marked.

const EI = preload("res://re4/EvdImporter.gd")
const RL = preload("res://re4/Re4Light.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const OUT := "/home/user/workspace/frames/r120cut1/"
const FPS := 29.97
const FRAME := 575
const FOV_SCALE := 0.752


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


func _ghost() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	_sky(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "sound": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	ap.speed_scale = 0.0
	ap.play("cuts")
	ap.seek(float(FRAME) / FPS, true)
	ap.speed_scale = 0.0
	await process_frame
	cam.fov = cam.fov * FOV_SCALE
	var body: MeshInstance3D = null
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		if String(n.get_parent().name) == "obm1a00":
			body = n
	print("Q body=", body != null)
	if body == null:
		quit()
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(OUT + "pick_base.png")
	var sets := [[14], [0], [30, 57], [0, 11, 14, 30, 57]]
	var i := 0
	for s in sets:
		for si in s:
			body.set_surface_override_material(int(si), _ghost())
		await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.save_png(OUT + "pick_off%d.png" % i)
		print("Q off set=%s -> pick_off%d.png" % [str(s), i])
		for si in s:
			body.set_surface_override_material(int(si), null)
		i += 1
	quit()
