extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc = ps.instantiate()
	root.add_child(sc)
	var pl = sc.get_node("Characters/pl0000")
	var sk: Skeleton3D = pl.get_node("Skeleton3D")
	var coat = pl.get_node("CoatPendulum")
	coat.process_mode = Node.PROCESS_MODE_DISABLED
	var ap: AnimationPlayer = sc.get_node("AnimationPlayer")
	ap.play("cuts")
	# deterministic: advance the animation and the solver by hand at the game's frame rate
	for f in 100:
		ap.advance(1.0 / 30.0)
		coat._process(1.0 / 30.0)
		if f in [30, 60, 99]:
			var worst := 0.0
			var wb := -1
			var line := ""
			for i in coat.links.size():
				var b: int = int(coat.links[i]["bone"])
				var r: Quaternion = sk.get_bone_pose_rotation(b)
				var a: float = rad_to_deg(r.get_angle())
				if a > worst:
					worst = a
					wb = b
				if i % 4 == 0:
					line += "b%d=%.0f " % [b, a]
			print("F%d worst=b%d %.1f  %s" % [f, wb, worst, line])
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png("res://../frames/coat_det.png")
	print("SHOT ok")
	quit()
