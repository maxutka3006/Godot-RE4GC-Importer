extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc = ps.instantiate()
	root.add_child(sc)
	var pl = sc.get_node("Characters/pl0000")
	var coat = pl.get_node_or_null("CoatPendulum")
	print("C node=", coat != null)
	if coat == null:
		quit()
		return
	print("C skel=", coat.skel != null, " links=", coat.links.size(), " parent=", coat.get_parent().name)
	var sk: Skeleton3D = pl.get_node("Skeleton3D")
	var ap: AnimationPlayer = sc.get_node("AnimationPlayer")
	ap.play("cuts")
	for f in 100:
		ap.advance(1.0 / 30.0)
		await process_frame
		if f in [29, 59, 89, 99]:
			var line := "F%d " % (f + 1)
			for b in [86, 90, 95, 100, 105, 109]:
				var q: Quaternion = sk.get_bone_pose_rotation(b)
				line += "b%d=%.1f " % [b, rad_to_deg(q.get_angle())]
			print(line)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png("res://../frames/coat_det2.png")
	print("SHOT ok")
	quit()
