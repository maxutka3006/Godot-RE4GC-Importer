extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"
const OUT = "/home/user/workspace/frames/"

var cam: Camera3D

func _initialize() -> void:
	_go()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("SHOT ", name, " mean=", snappedf(_mean(img), 0.0001))

func _mean(img: Image) -> float:
	var t := 0.0
	var n := 0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			var c: Color = img.get_pixel(x, y)
			t += c.r + c.g + c.b
			n += 3
	return t / float(max(n, 1))

func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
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
	sun.rotation = Vector3(-0.9, -0.6, 0.0)
	sun.light_energy = 1.4
	world.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 2000.0
	world.add_child(cam)
	cam.position = Vector3(-95.0, 3.2, 6.0)
	cam.look_at(Vector3(10.0, 2.0, -12.0))
	cam.current = true
	for mode in [false, true]:
		var st: Dictionary = SL.load_stage(DAS)
		var res: Dictionary = RS.build(st, {"collision": mode, "script_models": false})
		if not res.ok:
			print("BUILD fail ", res.error)
			quit()
			return
		world.add_child(res.root)
		print("BUILD sat=", mode, " polys=", int(res.stats.get("sat_polys", -1)), " tris=", int(res.stats.triangles))
		var satnode: Node = res.root.get_node_or_null("CollisionMesh")
		if satnode != null:
			for c in satnode.get_children():
				if c is MeshInstance3D:
					print("  SATBOX ", c.name, " aabb=", (c as MeshInstance3D).get_aabb())
		await _shot("sat_off" if not mode else "sat_on")
		world.remove_child(res.root)
		res.root.free()
	print("DONE")
	quit()
