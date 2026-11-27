extends SceneTree
## The shell over the frame is Block03/w036: a 60x12x61 m closed box with the camera inside. Hide it,
## then hide the other boxes that hold the camera too, and shoot the same start frame each time.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/g100w/"
const START := Vector3(-99.685, 1.2, -1.343)
const HIDE := ["Block03/w036", "Block04/w001", "Block04/w004", "Block03/w026"]


func _initialize() -> void:
	await _run()


func _hide(root: Node3D, who: String) -> int:
	var n := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var full: String = "%s/%s" % [str(mi.get_parent().name), str(mi.name)]
		if full == who:
			mi.visible = false
			n += 1
	return n


func _shot(_cam: Camera3D, name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := get_root().get_texture().get_image()
	img.save_png(OUT + name)
	print("W shot ", name)


func _run() -> void:
	get_root().size = Vector2i(1152, 648)
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"block_area_pos": START, "dedupe_overlap": -1})
	if not bool(r.get("ok", false)):
		print("W build failed")
		return
	var root: Node3D = r["root"]
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.52, 0.60, 0.70)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.58, 0.60, 0.64)
	e.ambient_light_energy = 1.1
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	get_root().add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	sun.light_energy = 1.4
	get_root().add_child(sun)
	var cam := Camera3D.new()
	get_root().add_child(cam)
	cam.current = true
	cam.near = 0.05
	cam.far = 400.0
	cam.fov = 60.0
	var d := Vector3(sin(2.246), 0.0, cos(2.246))
	cam.look_at_from_position(START, START + d * 14.0, Vector3.UP)
	await _shot(cam, "w_all.png")
	print("W hide w036=", _hide(root, "Block03/w036"))
	await _shot(cam, "w_no_shell.png")
	for who in ["Block04/w001", "Block04/w004", "Block03/w026"]:
		print("W hide ", who, "=", _hide(root, who))
	await _shot(cam, "w_no_boxes.png")
	print("W done")
	quit()
