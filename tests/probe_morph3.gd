extends SceneTree

func _shot(path: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("SHOT ", path)

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	for i in 4:
		await process_frame
	var ap: AnimationPlayer = sc.get_node_or_null("AnimationPlayer")
	ap.play("cuts")
	ap.seek(2.6, true)
	ap.speed_scale = 0.0
	for i in 3:
		await process_frame
	var head: MeshInstance3D = sc.get_node_or_null("Characters/pl0000/ev0001")
	var w: PackedFloat32Array = head.get("weights")
	print("W proc=", head.is_processing())
	var mm: Array = head.mesh.get_meta("morph", [])
	for e in mm:
		var dd: Array = (e as Dictionary).get("deltas", [])
		print("W surf deltas=", dd.size(), " base=", ((e as Dictionary).get("base", PackedVector3Array()) as PackedVector3Array).size())
	var l := "W n=%d " % w.size()
	for i in w.size():
		if absf(w[i]) > 0.001:
			l += "w%d=%.3f " % [i, w[i]]
	print(l)
	await _shot("res://../frames/mo_on.png")
	print("W applied_hidden=", head.get("applied"))
	for i in 33:
		head.set("w%d" % i, 0.0)
	for i in 3:
		await process_frame
	await _shot("res://../frames/mo_off.png")
	print("W applied_off=", head.get("applied"))
	var a: Image = Image.load_from_file("res://../frames/mo_on.png")
	var b: Image = Image.load_from_file("res://../frames/mo_off.png")
	var n := 0
	var x0 := a.get_width()
	var x1 := 0
	var y0 := a.get_height()
	var y1 := 0
	for y in a.get_height():
		for x in a.get_width():
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			if absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) > 0.02:
				n += 1
				x0 = mini(x0, x); x1 = maxi(x1, x); y0 = mini(y0, y); y1 = maxi(y1, y)
	print("DIFF px=", n, " box=", x0, ",", y0, "..", x1, ",", y1)
	quit()
