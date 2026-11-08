extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"
const OUT = "/home/user/workspace/frames/"
var cam: Camera3D

func _initialize() -> void:
	_go()

func _add_env(world: Node3D) -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.6
	we.environment = e
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -125, 0)
	sun.light_energy = 1.4
	world.add_child(sun)

func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + nm + ".png")
	print("SHOT %s" % nm)

func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	_add_env(world)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 65.0
	world.add_child(cam)
	cam.current = true
	for mode in [false, true]:
		var st: Dictionary = SL.load_stage(DAS, {})
		var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": true, "etc": mode})
		var holder: Node3D = res["root"]
		world.add_child(holder)
		for i in 2:
			await process_frame
		var nm := "etc_on" if mode else "etc_off"
		print("BUILD %s etc=%d emi=%d" % [nm, int(res.stats.get("etc_models", 0)), int(res.stats.get("emi_routes", 0))])
		cam.look_at_from_position(Vector3(-44.0, 3.2, -5.0), Vector3(-52.8, 1.0, -13.2), Vector3.UP)
		await _shot(nm + "_door")
		cam.look_at_from_position(Vector3(-30.0, 12.0, 6.0), Vector3(-62.0, 0.0, -25.0), Vector3.UP)
		await _shot(nm + "_wide")
		holder.queue_free()
		await process_frame
	print("DONE")
	quit()
