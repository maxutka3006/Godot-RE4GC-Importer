extends SceneTree
## Area 0 of r100 from the start point, with the light the other render scripts use.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/g100t/"


func _initialize() -> void:
	await _run()


func _shot(cam: Camera3D, pos: Vector3, target: Vector3, fov: float, name: String) -> void:
	cam.fov = fov
	cam.look_at_from_position(pos, target, Vector3.UP)
	await process_frame
	await RenderingServer.frame_post_draw
	var img := get_root().get_texture().get_image()
	img.save_png(OUT + name)
	print("T shot ", name)


func _run() -> void:
	get_root().size = Vector2i(1152, 648)
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"block_area": 0, "dedupe_overlap": -1})
	if not bool(r.get("ok", false)):
		print("T build failed: ", str(r.get("error", "")))
		return
	var st: Dictionary = r["stats"]
	print("T area=0 placed=%d meshes=%d tris=%d" % [int(st["placed"]), int(st["meshes"]), int(st["triangles"])])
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
	sun.shadow_enabled = false
	get_root().add_child(sun)
	await process_frame
	await process_frame
	var cam := Camera3D.new()
	get_root().add_child(cam)
	cam.current = true
	cam.near = 0.05
	cam.far = 400.0
	var s := Vector3(-99.685, 1.2, -1.343)
	var d := Vector3(sin(2.246), 0.0, cos(2.246))
	await _shot(cam, s, s + d * 14.0, 60.0, "t_start.png")
	await _shot(cam, s + d * 12.0 + Vector3(0.0, 1.2, 0.0), s + d * 26.0, 60.0, "t_ahead.png")
	await _shot(cam, s + Vector3(0.0, 22.0, 0.0) - d * 8.0, s, 70.0, "t_down.png")
	print("T done")
	quit()
