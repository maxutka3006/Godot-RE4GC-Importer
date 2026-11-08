extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	var ap: AnimationPlayer = null
	for n in sc.get_children():
		if n is AnimationPlayer:
			ap = n
	print("player=", ap)
	ap.play("cuts")
	for i in 5:
		await process_frame
	ap.seek(1.6, true)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../frames/k_all.png")
	print("shot all")
	var hair := sc.get_node_or_null("Characters/pl0000/hair") as Node3D
	print("hair=", hair)
	hair.visible = false
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../frames/k_nohair.png")
	print("shot nohair")
	quit(0)
