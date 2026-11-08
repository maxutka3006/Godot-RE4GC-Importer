extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"
const OUT = "/home/user/workspace/frames/"
var cam: Camera3D

func _initialize() -> void:
	_go()

func _add_env(world: Node3D) -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.6
	we.environment = e
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -125, 0)
	sun.light_energy = 1.4
	world.add_child(sun)

func _count(n: Node) -> int:
	var k := 0
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		k = 1
	for c in n.get_children():
		k += _count(c)
	return k

func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + nm + ".png")
	print("SHOT %s" % nm)

func _go() -> void:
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
		var nm := "blk_all" if b < 0 else "blk_%02d" % b
		print("BUILD %s meshes=%d tris=%d" % [nm, _count(holder), int(res["stats"].triangles)])
		cam.look_at_from_position(Vector3(-22.0, 110.0, 80.0), Vector3(-22.0, 0.0, -13.0), Vector3.UP)
		await _shot(nm)
		holder.queue_free()
		await process_frame
	print("DONE")
	quit()
