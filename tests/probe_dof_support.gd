extends SceneTree
## Does this machine render Godot's depth of field at all? Three boxes at 1, 3 and 10 m in front of
## a camera, captured with a strong near blur and without it.

const OUT := "/home/user/workspace/frames/dof2/"


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(640, 360)
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.25, 0.3)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.8, 0.2)
	for z in [1.0, 3.0, 10.0]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.4, 0.4, 0.4)
		mi.mesh = bm
		mi.material_override = mat
		mi.position = Vector3(0, 0.2, -z)
		world.add_child(mi)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.2, 0)
	cam.fov = 60.0
	world.add_child(cam)
	cam.current = true
	for strong in [false, true]:
		var a := CameraAttributesPractical.new()
		if strong:
			a.dof_blur_near_enabled = true
			a.dof_blur_near_distance = 4.0
			a.dof_blur_near_transition = 0.5
			a.dof_blur_amount = 1.0
		cam.attributes = a
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + ("support_%s.png" % ("strong" if strong else "plain")))
		print("S saved strong=%s amount=%.2f" % [str(strong), a.dof_blur_amount])
	quit()
