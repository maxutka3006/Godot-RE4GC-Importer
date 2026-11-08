extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"
const OUT = "/home/user/workspace/frames/"
var cam: Camera3D

func _initialize() -> void:
	_go()

## Flat background instead of the sky: whatever is left on screen is real geometry,
## so a hole in the ground no longer hides behind the sky's lower hemisphere.
func _add_env(world: Node3D) -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.0, 0.55, 0.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 1.2
	we.environment = e
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -40, 0)
	sun.light_energy = 1.1
	world.add_child(sun)

func _shot(path: String) -> void:
	await process_frame
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path.get_file())

func _go() -> void:
	var st: Dictionary = SL.load_stage(DAS)
	if not st.get("ok", false):
		print("MODE load fail")
		quit()
		return
	var world := Node3D.new()
	root.add_child(world)
	_add_env(world)
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 1200.0
	world.add_child(cam)
	cam.make_current()
	for mode in [false, true]:
		var opts := {"textures": true, "empty_grey": false}
		if mode:
			opts["skip_stub"] = true
		var res: Dictionary = RS.build(st, opts)
		if not res.get("ok", false):
			print("MODE build fail")
			quit()
			return
		var room: Node3D = res.root
		world.add_child(room)
		var tag := "bg_skip" if mode else "bg_keep"
		print("MODE ", tag, " tris=", int(res.stats.triangles))
		cam.position = Vector3(-38.0, 4.5, 26.0)
		cam.look_at(Vector3(12.0, 2.0, -12.0))
		await _shot(OUT + "g101_%s_wide.png" % tag)
		cam.position = Vector3(-6.0, 3.0, 8.0)
		cam.look_at(Vector3(6.0, 1.5, -4.0))
		await _shot(OUT + "g101_%s_close.png" % tag)
		room.queue_free()
		await process_frame
	print("DONE")
	quit()
