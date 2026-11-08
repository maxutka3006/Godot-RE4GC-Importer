extends SceneTree
## Which camera the viewport actually uses, and a picture after a jump and after a stepped seek.


func _cams(n: Node, out: Array) -> void:
	if n is Camera3D:
		out.append(n)
	for c in n.get_children():
		_cams(c, out)


func _run(stepped: bool) -> void:
	var sc: Node = (load("res://imported/r100s03_cuts.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	var ap: AnimationPlayer = sc.get_node("AnimationPlayer")
	ap.play("cuts")
	if stepped:
		var cur := 0.0
		for i in int(7.0 * 60.0):
			cur += 1.0 / 60.0
			ap.seek(cur, true)
			await process_frame
	else:
		ap.seek(7.0, true)
		for i in 5:
			await process_frame
	await RenderingServer.frame_post_draw
	var list: Array = []
	_cams(sc, list)
	var active: Camera3D = root.get_camera_3d()
	print("%s viewport_cam=%s" % ["STEP" if stepped else "JUMP", str(active != null)])
	for c in list:
		print("  cam %s pos=%s current=%s" % [c.name, str(c.global_position), str(c.current)])
	var img: Image = root.get_texture().get_image()
	img.save_png("res://../frames/cd_%s.png" % ("step" if stepped else "jump"))
	sc.queue_free()
	for i in 3:
		await process_frame


func _initialize() -> void:
	await _run(false)
	await _run(true)
	quit()
