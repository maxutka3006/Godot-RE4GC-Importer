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
	print("AP ", ap != null)
	if ap != null:
		ap.play("cuts")
		ap.seek(2.6, true)
	var head: MeshInstance3D = sc.get_node_or_null("Characters/pl0000/ev0001")
	if head == null:
		print("NO HEAD")
		quit(1)
		return
	var mm: Array = head.mesh.get_meta("morph", [])
	var nz := 0
	for e in mm:
		var dd: Array = (e as Dictionary).get("deltas", [])
		for a in dd:
			for x in (a as PackedVector3Array):
				if x != Vector3.ZERO:
					nz += 1
	print("M surf=", head.mesh.get_surface_count(), " meta=", mm.size(), " nonzero=", nz)
	var line := "W "
	for i in 33:
		var raw = head.get("w%d" % i)
		var v: float = float(raw) if raw != null else 0.0
		if absf(v) > 0.001:
			line += "w%d=%.3f " % [i, v]
	print(line)
	await _shot("res://../frames/mo_on.png")
	for i in 33:
		head.set("w%d" % i, 0.0)
	await _shot("res://../frames/mo_off.png")
	var a: Image = Image.load_from_file("res://../frames/mo_on.png")
	var b: Image = Image.load_from_file("res://../frames/mo_off.png")
	var n := 0
	var peak := 0.0
	for y in range(0, a.get_height(), 2):
		for x in range(0, a.get_width(), 2):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			var d: float = absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)
			if d > 0.02:
				n += 1
				peak = maxf(peak, d)
	print("DIFF px=", n, " peak=", peak)
	quit()
