extends SceneTree
## r101 on a flat green background. The camera basis is built by hand: look_at() called in the
## same frame as global_position kept using the previous transform, so every view was pitched up.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS := "/home/user/workspace/re4data/St1/r101.das"
const OUT := "/home/user/workspace/frames/r101green3/"

var world: Node3D
var cam: Camera3D


func _initialize() -> void:
	await _go()
	quit()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	world = Node3D.new()
	root.add_child(world)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.55, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 1.0, 1.0)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(Vector3(-0.55, -0.75, -0.35).normalized(), Vector3.UP)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	world.add_child(sun)

	var st: Dictionary = SL.load_stage(DAS)
	var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": true})
	var room: Node3D = res.root
	world.add_child(room)
	var s: Dictionary = res.stats
	print("R tris=%d meshes=%d placed=%d untextured=%d empty=%d" % [
		int(s.get("triangles", 0)), int(s.get("meshes", 0)), int(s.get("placed", 0)),
		int(s.get("untextured", 0)), int(s.get("empty_tex", 0))])

	cam = Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.1
	cam.far = 600.0
	world.add_child(cam)
	cam.current = true

	var c := Vector3(-15.5, 4.0, -22.8)
	await _shot("v1_iso", c, Vector3(1.0, 0.62, 1.0), 52.0)
	await _shot("v2_back", c, Vector3(-1.0, 0.45, -0.9), 52.0)
	await _shot("v3_street", Vector3(-15.5, 2.2, -22.8), Vector3(1.0, 0.12, 0.45), 40.0)
	await _shot("v4_top", c, Vector3(0.02, 1.0, 0.02), 46.0)
	print("R done")


func _shot(name: String, target: Vector3, dir: Vector3, dist: float) -> void:
	var p: Vector3 = target + dir.normalized() * dist
	var z: Vector3 = (target - p).normalized()
	cam.global_transform = Transform3D(Basis.looking_at(z, Vector3.UP), p)
	print("R %s pos=%s z=%s want=%s" % [name, p, -cam.global_transform.basis.z, z])
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
