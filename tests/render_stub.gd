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
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 1.6
	we.environment = env
	world.add_child(we)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 60.0
	world.add_child(cam)

	for tint in [Color(0, 0, 0), Color(1, 1, 1)]:
		var holder := Node3D.new()
		world.add_child(holder)
		var st: Dictionary = SL.load_stage(DAS, {})
		var res: Dictionary = RS.build(st, {"textures": true, "lights": false, "stub_tint": tint})
		holder.add_child(res["root"])
		for i in 3:
			await process_frame
		var nm: String = "stub_black" if tint.r < 0.5 else "stub_white"
		await _shot(nm, Vector3(-112.0, 3.2, -4.0), Vector3(-62.0, 1.6, -14.0))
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
	print("SHOT %s mean=%.4f" % [nm, _mean(img)])

func _mean(img: Image) -> float:
	var acc := 0.0
	var n := 0
	for y in range(0, img.get_height(), 8):
		for x in range(0, img.get_width(), 8):
			var c: Color = img.get_pixel(x, y)
			acc += 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			n += 1
	return acc / float(max(n, 1))
