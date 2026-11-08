extends SceneTree
## Area 0 with the cameras on the bridges, shot twice: everything, then with every surface whose
## albedo is see-through (the shadow cards and the invisible volumes) hidden. If the dark sheets
## over the bridge are shadow geometry, they vanish in the second frame and nothing else moves.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/g103a/"
const START := Vector3(-99.685, 1.2, -1.343)


func _initialize() -> void:
	await _run()


func _shot(cam: Camera3D, pos: Vector3, target: Vector3, fov: float, name: String) -> void:
	cam.fov = fov
	cam.look_at_from_position(pos, target, Vector3.UP)
	await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(OUT + name)
	print("S shot ", name)


func _alpha(mi: MeshInstance3D) -> float:
	if mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return 1.0
	var m: Material = mi.mesh.surface_get_material(0)
	if m is StandardMaterial3D:
		return (m as StandardMaterial3D).albedo_color.a
	return 1.0


func _run() -> void:
	var stage: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var r: Dictionary = RS.build(stage, {"block_area_pos": START, "room_works": true})
	if not bool(r.get("ok", false)):
		print("S build failed")
		return
	var root: Node3D = r["root"]
	get_root().add_child(root)
	await process_frame
	var all: Array = root.find_children("*", "MeshInstance3D", true, false)
	var soft: Array = []
	for mi in all:
		var a := _alpha(mi)
		if a < 0.99:
			soft.append(mi)
	print("S meshes=%d soft=%d" % [all.size(), soft.size()])
	for mi in soft:
		print("S soft %s alpha=%.2f" % [mi.name, _alpha(mi)])
	var cam := Camera3D.new()
	get_root().add_child(cam)
	cam.current = true
	cam.far = 900.0
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	light.light_energy = 1.1
	get_root().add_child(light)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.42, 0.55, 0.72)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.62, 0.68, 0.78)
	we.environment.ambient_light_energy = 0.65
	get_root().add_child(we)
	await process_frame
	await _shot(cam, Vector3(-30.0, 20.0, -60.0), Vector3(-80.0, 5.0, -12.0), 55.0, "a_full.png")
	await _shot(cam, Vector3(-20.0, 260.0, 0.0), Vector3(-20.0, 0.0, 0.0), 60.0, "c_air_full.png")
	for mi in soft:
		mi.visible = false
	await process_frame
	await _shot(cam, Vector3(-30.0, 20.0, -60.0), Vector3(-80.0, 5.0, -12.0), 55.0, "b_noshadow.png")
	await _shot(cam, Vector3(-20.0, 260.0, 0.0), Vector3(-20.0, 0.0, 0.0), 60.0, "d_air_noshadow.png")
	print("S done")
	quit()
