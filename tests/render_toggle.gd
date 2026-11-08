extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"
const OUT = "/home/user/workspace/frames/"
var cam: Camera3D

func _initialize() -> void:
	_go()

func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.4
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -120.0, 0.0)
	sun.light_energy = 2.2
	sun.shadow_enabled = false
	world.add_child(sun)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 60.0
	cam.current = true
	world.add_child(cam)
	var st: Dictionary = SL.load_stage(DAS, {})
	for want in [true, false]:
		var res: Dictionary = RS.build(st, {"textures": true, "script_models": want})
		var node: Node3D = res["root"]
		world.add_child(node)
		var s: Dictionary = res.stats
		print("STATS script_models=%s script=%d tris=%d" % [str(want),
				int(s.get("script_models", 0)), int(s.triangles)])
		await _shot("tog_%s" % ("on" if want else "off"), Vector3(-98.3, 2.2, 6.6),
				Vector3(-102.5, 1.3, 1.95))
		world.remove_child(node)
		node.free()
	print("DONE")
	quit()

func _shot(nm: String, from: Vector3, to: Vector3) -> void:
	cam.look_at_from_position(from, to)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + nm + ".png")
	print("SHOT ", nm)
