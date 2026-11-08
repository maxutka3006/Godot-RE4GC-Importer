extends SceneTree
const Parser := preload("res://re4/RE4BinaryParser.gd")
const MB := preload("res://re4/MeshBuilder.gd")

func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var ev: Dictionary = Parser.parse_event(d)
	var bins := {}
	for it in ev.items:
		bins[String(it.label)] = it.data
	var m: Dictionary = MB.parse(bins["event/model/ev0000/ev0001.bin"])
	var am: ArrayMesh = MB.to_array_mesh(m, {"bones": true, "max_shapes": 29})
	print("surfaces=%d shapes=%d" % [am.get_surface_count(), am.get_blend_shape_count()])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.9, 0.7, 0.6)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = mat
	root.add_child(mi)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.72, 0.9)
	cam.look_at_from_position(Vector3(0, 1.72, 0.9), Vector3(0, 1.7, 0))
	root.add_child(cam)
	cam.current = true
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40, 30, 0)
	root.add_child(light)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../frames/solo_w0.png")
	for i in am.get_blend_shape_count():
		mi.set("blend_shapes/shape_%d" % i, 0.5)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../frames/solo_w1.png")
	print("shot")
	quit(0)
