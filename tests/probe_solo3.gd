extends SceneTree
const Parser := preload("res://re4/RE4BinaryParser.gd")
const MB := preload("res://re4/MeshBuilder.gd")

func _shot(name: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../frames/%s.png" % name)
	print("shot ", name)

func _setup(am: ArrayMesh) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.9, 0.7, 0.6)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = mat
	root.add_child(mi)
	return mi

func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var ev: Dictionary = Parser.parse_event(d)
	var bins := {}
	for it in ev.items:
		bins[String(it.label)] = it.data
	var m: Dictionary = MB.parse(bins["event/model/ev0000/ev0001.bin"])
	var cam := Camera3D.new()
	cam.look_at_from_position(Vector3(0, 1.72, 0.9), Vector3(0, 1.7, 0))
	root.add_child(cam)
	cam.current = true
	var am: ArrayMesh = MB.to_array_mesh(m, {"bones": true})
	var mi := _setup(am)
	mi.set("blend_shapes/shape_3", 1.0)
	await _shot("s3_rel")
	mi.queue_free()
	# single-surface mesh: build the first display list only
	var m1: Dictionary = m.duplicate(true)
	m1["parts"] = [m["parts"][0]]
	var am1: ArrayMesh = MB.to_array_mesh(m1, {"bones": true})
	print("one surface: surfaces=%d shapes=%d" % [am1.get_surface_count(), am1.get_blend_shape_count()])
	var mi1 := _setup(am1)
	mi1.set("blend_shapes/shape_3", 1.0)
	await _shot("s3_one_surf")
	quit(0)
