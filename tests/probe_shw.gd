extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	var ap: AnimationPlayer = null
	for n in sc.get_children():
		if n is AnimationPlayer:
			ap = n
		if n.name == "Characters":
			for c in n.get_children():
				var a := c.get_node_or_null("AnimationPlayer")
				if a != null:
					ap = a
	print("player ", ap.name if ap else "none")
	ap.play("cuts")
	for i in 6:
		await process_frame
	ap.seek(2.6, true)
	for i in 4:
		await process_frame
	var head: MeshInstance3D = sc.get_node_or_null("Characters/pl0000/ev0001")
	print("head ", head)
	if head != null:
		var am: ArrayMesh = head.mesh
		var w := []
		for i in am.get_blend_shape_count():
			w.append(snappedf(head.get("blend_shapes/shape_%d" % i), 0.001))
		print("weights ", w)
		var vis := 0.0
		for i in am.get_blend_shape_count():
			vis = maxf(vis, absf(float(w[i])))
		# screenshot with the animation
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../frames/w_anim.png")
		for i in am.get_blend_shape_count():
			head.set("blend_shapes/shape_%d" % i, 0.0)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../frames/w_zero.png")
		print("saved")
	quit(0)
