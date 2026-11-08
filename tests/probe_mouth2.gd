extends SceneTree

func _shot(path: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	for i in 4:
		await process_frame
	var ap: AnimationPlayer = sc.get_node_or_null("AnimationPlayer")
	ap.play("cuts")
	ap.seek(1.6, true)
	ap.pause()
	var head: MeshInstance3D = sc.get_node_or_null("Characters/pl0000/ev0001")
	var on := ""
	for i in 12:
		var raw = head.get("w%d" % i)
		if raw != null and absf(float(raw)) > 0.01:
			on += " w%d=%.3f" % [i, float(raw)]
	print("M as-is", on)
	await _shot("res://../frames/mt_a.png")
	head.set("w3", 0.0)
	head.set("w2", 0.0)
	head.set("w4", 0.0)
	await _shot("res://../frames/mt_b.png")
	print("SHOT done")
	quit()
