extends SceneTree
## The 5th frame of cut 1 of r120s00 rendered twice: the event alone and the room alone. The room
## works around the camera are opaque (their textures measure alpha 1.00), so the question is which
## of the two puts them in front of the cabin — the car model failing to draw, or the foliage
## standing where the car should be.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const ROOM := "/home/user/workspace/re4data/St1/r120.das"
const OUT := "/home/user/workspace/frames/r120cut1/"
const FOV_SCALE := 0.752
const CUT1_START := 19.0
const FPS := 29.97
const FRAME := 4


func _initialize() -> void:
	_go()


func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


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
			"fade_in": false, "texrender": true, "texrender_cuts": "0,2,6", "sound": false})
	print("S event ok=", ev.get("ok", false))
	for e in imp.errors:
		print("S err ", e)
	var rn: Node3D = ev["root"]
	world.add_child(rn)

	var ev_meshes: Array = []
	_collect(rn, ev_meshes)
	var car := 0
	for mi in ev_meshes:
		if String(mi.name).begins_with("obm1a00") or String(mi.name).begins_with("obm3000"):
			car += 1
			var b: AABB = mi.global_transform * mi.mesh.get_aabb() if mi.mesh != null else AABB()
			print("S ev %-24s global=%s size=(%.2f,%.2f,%.2f) vis=%s" % [mi.name,
					b.get_center(), b.size.x, b.size.y, b.size.z, str(mi.visible)])
	print("S ev meshes=", ev_meshes.size(), " car_parts=", car)

	var st = SL.load_stage(ROOM)
	var rr = RS.build(st, {"build_meshes": true, "textures": true,
			"empty_grey": false, "script_models": true, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	print("S room stats=", rr.get("stats", {}))
	# the room hangs off the world, not off the event root: as a child of the event it would go dark
	# together with it, and the room-only shot would show the sky instead of the room
	world.add_child(rr["root"])

	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var t: float = CUT1_START + float(FRAME) / FPS
	ap.speed_scale = 0.0
	ap.play("cuts")
	ap.seek(t, true)
	ap.speed_scale = 0.0
	await process_frame
	cam.fov = cam.fov * FOV_SCALE

	var room_root: Node3D = rr["root"]
	room_root.visible = false
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + "cut1_ev_only.png")
	print("S shot ev_only t=%.4f fov=%.2f" % [t, cam.fov])

	room_root.visible = true
	rn.visible = false
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + "cut1_room_only.png")
	print("S shot room_only")
	quit()
