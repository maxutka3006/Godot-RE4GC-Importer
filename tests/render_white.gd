extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"
const OUT = "/home/user/workspace/frames/"
var cam: Camera3D
var white: StandardMaterial3D

func _initialize() -> void:
	_go()

func _add_env(world: Node3D) -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.06, 0.09)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(1, 1, 1)
	e.ambient_light_energy = 1.0
	we.environment = e
	world.add_child(we)

func _apply(n: Node) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		(n as MeshInstance3D).material_override = white
		(n as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_apply(c)

func _count(n: Node, uniq: Dictionary) -> int:
	var k := 0
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		k = 1
		uniq[(n as MeshInstance3D).mesh.get_instance_id()] = true
	for c in n.get_children():
		k += _count(c, uniq)
	return k

func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + nm + ".png")
	print("SHOT %s" % nm)

func _go() -> void:
	white = StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color(0.82, 0.85, 0.88)
	white.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	var world := Node3D.new()
	root.add_child(world)
	_add_env(world)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 60.0
	world.add_child(cam)
	cam.current = true
	for b in [-1, 1, 2, 3, 4]:
		var st: Dictionary = SL.load_stage(DAS, {})
		var res: Dictionary = RS.build(st, {"textures": true, "block": b})
		var holder: Node3D = res["root"]
		world.add_child(holder)
		for i in 2:
			await process_frame
		_apply(holder)
		var uniq := {}
		var nodes := _count(holder, uniq)
		var nm := "wh_all" if b < 0 else "wh_%02d" % b
		print("BUILD %s nodes=%d uniq=%d tris=%d" % [nm, nodes, uniq.size(), int(res["stats"].triangles)])
		cam.look_at_from_position(Vector3(-22.0, 110.0, 80.0), Vector3(-22.0, 0.0, -13.0), Vector3.UP)
		await _shot(nm)
		if b < 0:
			cam.look_at_from_position(Vector3(-95.0, 16.0, 34.0), Vector3(10.0, 3.0, -12.0), Vector3.UP)
			await _shot("wh_low")
		holder.queue_free()
		await process_frame
	print("DONE")
	quit()
