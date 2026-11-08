extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	var ap: AnimationPlayer = sc.get_node_or_null("Characters/pl0000/AnimationPlayer")
	ap.play("cuts")
	for i in 6:
		await process_frame
	ap.seek(1.6, true)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../frames/h_all.png")
	var hair: Node = sc.get_node_or_null("Characters/pl0000/hair")
	if hair != null:
		hair.visible = false
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../frames/h_nohair.png")
	var head: Node = sc.get_node_or_null("Characters/pl0000/ev0001")
	print("head pos=", (head as Node3D).global_position, " vis=", head.visible)
	if head != null:
		head.visible = false
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://../frames/h_nohead.png")
	quit(0)
