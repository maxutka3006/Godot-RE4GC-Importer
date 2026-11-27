extends SceneTree
## Leon's head, close up: the brow as the model actually draws it, and the hair cards with the
## scissor they have now. The second shot blends those cards instead, which is what the game does
## with a texture whose alpha is a gradient.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/head"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.17, 0.19)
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
	if not res.get("ok", false):
		print("R fail %s" % String(res.get("error", "")))
		quit()
		return
	var rn: Node3D = res.get("root", null)
	world.add_child(rn)

	var head: Node3D = null
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		if String(n.name) == "head":
			head = n as Node3D
			break
	if head == null:
		print("R no head")
		quit()
		return
	await process_frame
	var box: AABB = (head as MeshInstance3D).get_aabb()
	var c: Vector3 = (head as MeshInstance3D).global_transform * box.get_center()
	var sz: Vector3 = box.size
	print("R head at %.3f,%.3f,%.3f size=%.3f,%.3f,%.3f" % [c.x, c.y, c.z, sz.x, sz.y, sz.z])

	var cam := Camera3D.new()
	cam.fov = 24.0
	world.add_child(cam)
	var dist: float = maxf(sz.y, sz.x) * 2.6
	cam.global_position = c + Vector3(0.0, sz.y * 0.05, dist)
	cam.look_at(c, Vector3.UP)
	await _shot(cam, "a_now")

	# hair cards: blend instead of cut
	var n_changed := 0
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if String(mi.name) != "hair":
			continue
		for si in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(si)
			if m == null:
				m = mi.mesh.surface_get_material(si)
			if not (m is BaseMaterial3D):
				continue
			var bm := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
			bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
			bm.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(si, bm)
			n_changed += 1
	print("R hair blended surfaces=%d" % n_changed)
	await _shot(cam, "b_blend")
	print("R done")
	quit()


func _shot(cam: Camera3D, tag: String) -> void:
	cam.current = true
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var p := "%s/%s.png" % [OUT, tag]
	var err := img.save_png(p)
	print("R shot %s err=%d" % [tag, err])
