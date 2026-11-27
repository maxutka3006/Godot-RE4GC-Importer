extends SceneTree
## r120 from above, orthographic: how much of the room the built geometry actually covers.
## Flat, unlit colours, no sky, so a gap in the ground is a gap in the picture.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const PATH := "/home/user/workspace/re4data/St1/r120.das"
const OUT := "/home/user/workspace/frames/r120top/"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var st: Dictionary = SL.load_stage(PATH)
	var r: Dictionary = RS.build(st, {"script_models": true, "etc_models": true})
	var root: Node3D = r["root"]
	get_root().add_child(root)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.06, 0.07, 0.09)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 1.0
	env.environment = e
	get_root().add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_energy = 1.2
	get_root().add_child(sun)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 300.0
	cam.far = 900.0
	cam.position = Vector3(-32.0, 260.0, -32.0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	get_root().add_child(cam)
	cam.current = true

	await process_frame
	await process_frame
	await process_frame
	var img: Image = get_root().get_texture().get_image()
	img.save_png(OUT + "top.png")
	print("R saved " + OUT + "top.png " + str(img.get_size()))
	quit()
