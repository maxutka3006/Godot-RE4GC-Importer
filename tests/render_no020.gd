extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"
const OUT = "/home/user/workspace/frames/"
var cam: Camera3D

func _initialize() -> void:
	_go()

func _add_env(world: Node3D) -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.15, 0.25, 0.15)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 2.0
	we.environment = e
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -40, 0)
	sun.light_energy = 1.4
	world.add_child(sun)

func _shot(path: String) -> void:
	await process_frame
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", path.get_file())

func _go() -> void:
	var st: Dictionary = SL.load_stage(DAS)
	var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": false})
	var room: Node3D = res.root
	root.add_child(room)
	var world := Node3D.new()
	root.add_child(world)
	_add_env(world)
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 1500.0
	world.add_child(cam)
	cam.make_current()
	var target: MeshInstance3D = room.find_child("w020", true, false)
	var a: AABB = target.transform * target.get_aabb()
	var c: Vector3 = a.position + a.size * 0.5
	print("BOX w020 c=(%.1f,%.1f,%.1f) size=(%.1f,%.1f,%.1f)" % [c.x, c.y, c.z, a.size.x, a.size.y, a.size.z])
	cam.position = c + Vector3(4.0, 3.5, 6.5)
	cam.look_at(c)
	await _shot(OUT + "no020_all.png")
	var keep := ["w019", "w020", "w021"]
	for n in room.find_children("*", "MeshInstance3D", true, false):
		n.visible = keep.has(String(n.name))
	await _shot(OUT + "no020_only.png")
	for n in room.find_children("*", "MeshInstance3D", true, false):
		n.visible = true
	cam.position = Vector3(-38.0, 4.5, 26.0)
	cam.look_at(Vector3(12.0, 2.0, -12.0))
	await _shot(OUT + "no020_wide.png")
	print("DONE")
	quit()
