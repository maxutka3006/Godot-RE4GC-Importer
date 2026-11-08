extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"
const OUT = "/home/user/workspace/frames/"
var cam: Camera3D
var sun: DirectionalLight3D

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
	e.ambient_light_energy = 1.0
	env.environment = e
	world.add_child(env)
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0.0)
	sun.light_energy = 1.2
	world.add_child(sun)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 60.0
	world.add_child(cam)

	for use_lights in [false, true]:
		var holder := Node3D.new()
		world.add_child(holder)
		var st: Dictionary = SL.load_stage(DAS, {})
		var res: Dictionary = RS.build(st, {"textures": true, "lights": use_lights})
		var room: Node3D = res["root"]
		holder.add_child(room)
		for i in 3:
			await process_frame
		var st2: Dictionary = res.get("stats", {})
		print("LIGHTS mode=%s lights=%d placed=%d tris=%d" % [str(use_lights),
			int(st2.get("lights", 0)), int(st2.get("placed", 0)), int(st2.get("triangles", 0))])
		sun.visible = not use_lights
		await _shot("lit_%s_top" % ("on" if use_lights else "off"), Vector3(-22.8, 120.0, 120.0), Vector3(-22.8, 0.0, -14.3))
		holder.queue_free()
		for i in 2:
			await process_frame
	print("DONE")
	quit()

func _shot(nm: String, pos: Vector3, look: Vector3) -> void:
	cam.look_at_from_position(pos, look)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + nm + ".png")
	var bg: Color = img.get_pixel(2, 2)
	var n := 0
	var total := 0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			total += 1
			if not img.get_pixel(x, y).is_equal_approx(bg):
				n += 1
	print("SHOT %s cover=%d mean=%.4f" % [nm, n, _mean(img)])

func _mean(img: Image) -> float:
	var acc := 0.0
	var n := 0
	for y in range(0, img.get_height(), 8):
		for x in range(0, img.get_width(), 8):
			var c: Color = img.get_pixel(x, y)
			acc += 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			n += 1
	return acc / float(max(n, 1))
