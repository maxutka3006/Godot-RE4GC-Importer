extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	for i in 4:
		await process_frame
	var ap: AnimationPlayer = sc.get_node_or_null("AnimationPlayer")
	ap.play("cuts")
	var pl: Node = sc.get_node_or_null("Characters/pl0000")
	var names := []
	for c in pl.get_children():
		if c is MeshInstance3D:
			names.append("%s(vis=%s)" % [c.name, str(c.visible)])
	print("H parts: ", " ".join(names))
	for t in [1.6, 2.6]:
		ap.seek(t, true)
		ap.pause()
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		var nm := "res://../frames/hd_%s.png" % str(t)
		img.save_png(nm)
		print("H shot ", nm)
		ap.play("cuts")
	quit()
