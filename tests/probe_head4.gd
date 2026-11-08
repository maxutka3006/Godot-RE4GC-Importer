extends SceneTree

func _shot(label: String) -> void:
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../frames/hw_%s.png" % label)
	print("SHOT ", label)

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	for i in 3:
		await process_frame
	var ap: AnimationPlayer = sc.get_node("AnimationPlayer")
	ap.play("cuts")
	ap.seek(2.6, true)
	ap.pause()
	await _shot("anim")
	var total := 0
	for n in sc.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var cnt: int = mi.mesh.get_blend_shape_count()
		if cnt == 0:
			continue
		var vals := []
		for i in cnt:
			vals.append(snappedf(mi.get_blend_shape_value(i), 0.001))
		print("MESH %s shapes=%d vis=%s w=%s" % [mi.name, cnt, str(mi.visible), str(vals)])
		total += 1
	print("MESHES_WITH_SHAPES=%d" % total)
	for n in sc.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_blend_shape_count():
			mi.set_blend_shape_value(i, 0.0)
	await _shot("zero")
	quit()
