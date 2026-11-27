extends SceneTree
## ev0001 carries the face on surface 0 and a 64x64 lash card on surface 1, and only surface 1 has
## real alpha: 89 of 256 samples sit strictly between clear and solid. The card is cut at 0.0039,
## which turns every soft texel solid. Four angles around the head, each one as it is and blended.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/eyes/"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(512, 512)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.34, 0.35, 0.37)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 1.0
	env.environment = e
	world.add_child(env)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-40, 35, 0)
	dl.light_energy = 1.1
	world.add_child(dl)

	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": true})
	var rn: Node3D = res["root"]
	var keep: Node3D = null
	for c in rn.get_children():
		if String(c.name).begins_with("pl0000"):
			keep = c
	for c in rn.get_children():
		if c != keep:
			rn.remove_child(c)
	world.add_child(rn)

	var ev1: MeshInstance3D = null
	for n in keep.find_children("*", "MeshInstance3D", true, false):
		if String(n.name) == "ev0001":
			ev1 = n as MeshInstance3D
	if ev1 == null:
		print("E no ev0001")
		quit()
		return
	await process_frame
	var box: AABB = ev1.get_aabb()
	var c: Vector3 = ev1.global_transform * box.get_center()
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 20.0
	cam.current = true
	var orig := ev1.get_surface_override_material(1)
	if orig == null:
		orig = ev1.mesh.surface_get_material(1)
	for ai in 4:
		var a := ai * PI / 2.0
		var face_c: Vector3 = c + Vector3(0.0, box.size.y * 0.13, 0.0)
		var fd: float = maxf(box.size.y, maxf(box.size.x, box.size.z)) * 3.2 * 0.55
		cam.global_position = face_c + Vector3(sin(a), 0.04, cos(a)) * fd
		cam.look_at(face_c, Vector3.UP)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT + "a%d_cut.png" % ai)
		var bm := (orig as BaseMaterial3D).duplicate() as BaseMaterial3D
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		bm.alpha_scissor_threshold = 0.0039
		bm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
		ev1.set_surface_override_material(1, bm)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT + "a%d_old.png" % ai)
		ev1.set_surface_override_material(1, orig)
		print("E a%d done" % ai)
	quit()
