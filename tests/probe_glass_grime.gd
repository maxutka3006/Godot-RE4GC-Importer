extends SceneTree
## Which pane carries the mottled "grime" over the left windshield of r120s00 cut 1. Lists every
## car mesh with its size, distance to the camera and first textures, then renders the frame with
## obm3010f hidden and with the six obm3000* panes hidden — one of the two has to be the blotches.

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
	print("D shot %s fov=%.2f" % [name, cam.fov])


func _texinfo(mi: MeshInstance3D) -> String:
	var mesh: Mesh = mi.mesh
	if mesh == null:
		return "nome"
	var s := ""
	for si in mini(mesh.get_surface_count(), 3):
		var m: Material = mesh.surface_get_material(si)
		if m is BaseMaterial3D:
			var b: BaseMaterial3D = m
			var t: Texture2D = b.albedo_texture
			var dim: Vector2i = t.get_size() if t != null else Vector2i.ZERO
			s += " s%d=%dx%d/%.2f" % [si, dim.x, dim.y, b.albedo_color.a]
	return s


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

	var cands: Array = []
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		var par := String(n.get_parent().name)
		if not par.begins_with("obm"):
			continue
		var mi: MeshInstance3D = n
		var sz: Vector3 = mi.get_aabb().size
		if sz.x * sz.y * sz.z <= 0.0005:
			continue
		var d: float = mi.global_position.distance_to(cam.global_position)
		print("P %s par=%s size=(%.2f,%.2f,%.2f) d=%.2f%s" %
				[mi.name, par, sz.x, sz.y, sz.z, d, _texinfo(mi)])
		cands.append([par, mi])

	await _shot(cam, "g_base")

	var h1: Array = []
	for c in cands:
		if String(c[0]).begins_with("obm3010"):
			h1.append(c[1])
			c[1].visible = false
	print("P hid3010=%d" % h1.size())
	await _shot(cam, "g_no3010")
	for mi in h1:
		mi.visible = true

	var h2: Array = []
	for c in cands:
		if String(c[0]).begins_with("obm3000"):
			h2.append(c[1])
			c[1].visible = false
	print("P hid3000=%d" % h2.size())
	await _shot(cam, "g_no3000")
	quit()
