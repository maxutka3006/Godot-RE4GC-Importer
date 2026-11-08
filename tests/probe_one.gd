extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	var ap: AnimationPlayer = sc.get_node("AnimationPlayer")
	ap.play("cuts")
	for i in 5:
		await process_frame
	ap.seek(1.6, true)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../frames/m_all.png")
	print("shot")
	quit(0)
