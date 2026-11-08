extends SceneTree
## Area of r100 picked by the start point itself, through the BLK trigger volumes, instead of a
## number typed into the script. Same light and cameras as g100t.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/g100v/"


func _initialize() -> void:
	await _run()


func _shot(cam: Camera3D, pos: Vector3, target: Vector3, fov: float, name: String) -> void:
	cam.fov = fov
	cam.look_at_from_position(pos, target, Vector3.UP)
	await process_frame
	await RenderingServer.frame_post_draw
	var img := get_root().get_texture().get_image()
	img.save_png(OUT + name)
	print("V shot ", name)


func _run() -> void:
	get_root().size = Vector2i(1152, 648)
	var s := Vector3(-99.685, 1.2, -1.343)
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	# the volumes are stored in thousandths of a metre, so the point goes in the same units
	var r: Dictionary = RS.build(stage, {
		"block_area_pos": Vector3(s.x * 1000.0, s.y * 1000.0, s.z * 1000.0),
		"dedupe_overlap": -1,
	})
	if not bool(r.get("ok", false)):
		print("V build failed: ", str(r.get("error", "")))
		quit()
		return
	var st: Dictionary = r["stats"]
	print("V area by point placed=%d meshes=%d tris=%d" % [
		int(st["placed"]), int(st["meshes"]), int(st["triangles"])])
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
	var d := Vector3(sin(2.246), 0.0, cos(2.246))
	await _shot(cam, s, s + d * 14.0, 60.0, "v_start.png")
	await _shot(cam, s + d * 12.0 + Vector3(0.0, 1.2, 0.0), s + d * 26.0, 60.0, "v_ahead.png")
	await _shot(cam, s + Vector3(0.0, 22.0, 0.0) - d * 8.0, s, 70.0, "v_down.png")
	print("V done")
	quit()
