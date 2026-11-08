extends SceneTree

func _shot(ap: AnimationPlayer, t: float, nm: String) -> void:
	ap.seek(t, true)
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png("res://../frames/hair_%s.png" % nm)
	print("SHOT %s t=%.1f" % [nm, t])

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc = ps.instantiate()
	root.add_child(sc)
	var ap: AnimationPlayer = sc.get_node("AnimationPlayer")
	ap.play("cuts")
	for pair in [[2.6, "26"], [8.0, "80"]]:
		await _shot(ap, pair[0], pair[1])
	quit()
