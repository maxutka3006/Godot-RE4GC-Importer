extends SceneTree
## r101 with the SAT ground and its slopes, from a height that clears the roofs.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const OUT := "/home/user/workspace/frames/r101now/"

var cam: Camera3D

func _initialize() -> void:
	await _run()

func _shot(pos: Vector3, look: Vector3, name: String, up: Vector3 = Vector3.UP) -> void:
	cam.global_position = pos
	cam.look_at(look, up)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(OUT + name + ".png")
	print("R shot %s" % name)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.28, 0.10)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.62)
	env.ambient_light_energy = 0.75
	var we := WorldEnvironment.new()
	we.environment = env
	get_root().add_child(we)

	var st: Dictionary = SL.load_stage("/home/user/workspace/re4data/St1/r101.das")
	var res: Dictionary = RS.build(st, {"textures": true, "sat_ground": true, "sat_ground_slopes": true, "sat_ground_tile": 8})
	var root: Node3D = res.root
	get_root().add_child(root)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	sun.light_energy = 1.1
	get_root().add_child(sun)
	print("C tris=%d placed=%d ground=%d err=%d"
		% [int(res.stats.get("triangles", 0)), int(res.stats.get("placed", 0)),
		   int(res.stats.get("ground_polys", 0)), int(res.stats.get("errors", []).size())])

	cam = Camera3D.new()
	cam.fov = 50
	cam.far = 2000.0
	get_root().add_child(cam)
	cam.current = true

	await _shot(Vector3(-30.0, 16.0, 34.0), Vector3(-2.0, 7.0, -2.0), "r1_iso")
	await _shot(Vector3(-0.3, 44.0, 0.2), Vector3(-0.3, 0.0, 0.0), "r2_top", Vector3(0, 0, -1))
	await _shot(Vector3(-11.5, 4.0, 12.0), Vector3(-9.7, 1.0, 0.0), "r3_ground")
	print("R done")
	quit()
