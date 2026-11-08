extends SceneTree
## r101 on the same green background as render_r101_final, with the ETC models switched on, so
## the two sheets differ only by the 27 doors, ladders, windows and racks. The last two shots walk
## up to a ladder and a door on purpose: at the overview distance they are a few pixels.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS := "/home/user/workspace/re4data/St1/r101.das"
const OUT := "/home/user/workspace/frames/r101etc/"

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
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(Vector3(-0.55, -0.75, -0.35).normalized(), Vector3.UP)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	world.add_child(sun)

	var st: Dictionary = SL.load_stage(DAS)
	var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": true, "etc_models": true})
	var room: Node3D = res.root
	world.add_child(room)
	var s: Dictionary = res.stats
	print("R tris=%d meshes=%d placed=%d etc_models=%d etc_tris=%d etc_skipped=%d etc_no_tpl=%d emi=%d" % [
		int(s.get("triangles", 0)), int(s.get("meshes", 0)), int(s.get("placed", 0)),
		int(s.get("etc_models", 0)), int(s.get("etc_tris", 0)), int(s.get("etc_skipped", 0)),
		int(s.get("etc_no_tpl", 0)), int(s.get("emi_routes", 0))])
	var names: Array = []
	for c in room.get_node_or_null("EtcModels").get_children() if room.get_node_or_null("EtcModels") != null else []:
		names.append(c.name)
	print("R etc nodes=", names.size(), " ", names)

	cam = Camera3D.new()
	cam.fov = 58.0
	cam.near = 0.1
	cam.far = 800.0
	world.add_child(cam)
	cam.current = true
	await process_frame
	await process_frame

	await _shot("a_iso", Vector3(-15.5, 4.5, -22.8), Vector3(1.0, 0.55, 1.0), 56.0)
	await _shot("b_low", Vector3(-15.5, 5.0, -22.8), Vector3(-0.5, 0.30, 1.0), 50.0)
	await _shot("c_close", Vector3(-15.5, 6.0, -22.8), Vector3(0.7, 0.28, 0.8), 27.0)
	await _shot("d_top", Vector3(-15.5, 2.0, -22.8), Vector3(0.03, 1.0, 0.03), 48.0)
	# the ladder at ETS no 0x05 sits at (4036, 902, 8500) mm, the iron door 0x0b at (-938, 4200, -13150)
	await _shot("e_ladder", Vector3(4.036, 0.902, 8.5), Vector3(1.0, 0.35, 1.0), 6.0)
	await _shot("f_door", Vector3(-0.938, 4.2, -13.15), Vector3(0.6, 0.25, 1.0), 5.0)
	print("R done")


func _shot(name: String, target: Vector3, dir: Vector3, dist: float) -> void:
	var p: Vector3 = target + dir.normalized() * dist
	cam.global_transform = Transform3D(Basis.looking_at((target - p).normalized(), Vector3.UP), p)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("R saved ", name, " pos=", p)
