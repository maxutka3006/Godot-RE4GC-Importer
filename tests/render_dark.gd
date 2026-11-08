extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"
const OUT = "/home/user/workspace/frames/"
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment

func _initialize() -> void:
	_go()

func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	we.environment = env
	world.add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0.0)
	sun.light_energy = 1.2
	world.add_child(sun)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 60.0
	world.add_child(cam)

	# one build without the room lights: the sun pass and the ambient-only pass
	var holder := Node3D.new()
	world.add_child(holder)
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true, "lights": false})
	holder.add_child(res["root"])
	for i in 3:
		await process_frame
	var st1: Dictionary = res.get("stats", {})
	print("BUILD a tris=%d placed=%d" % [int(st1.get("triangles", 0)), int(st1.get("placed", 0))])
	await _shot("dk_sun", Vector3(-112.0, 3.2, -4.0), Vector3(-62.0, 1.6, -14.0))
	sun.visible = false
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 2.0
	await _shot("dk_amb", Vector3(-112.0, 3.2, -4.0), Vector3(-62.0, 1.6, -14.0))
	holder.queue_free()
	for i in 2:
		await process_frame

	# the same view under the room's own light cut
	var holder2 := Node3D.new()
	world.add_child(holder2)
	var st2: Dictionary = SL.load_stage(DAS, {})
	var res2: Dictionary = RS.build(st2, {"textures": true, "lights": true})
	holder2.add_child(res2["root"])
	for i in 3:
		await process_frame
	var st3: Dictionary = res2.get("stats", {})
	print("BUILD b lights=%d" % int(st3.get("lights", 0)))
	await _shot("dk_lit", Vector3(-112.0, 3.2, -4.0), Vector3(-62.0, 1.6, -14.0))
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
