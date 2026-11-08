extends SceneTree

func _shot(ap: AnimationPlayer, t: float, nm: String) -> void:
	ap.seek(t, true)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png("res://../frames/%s.png" % nm)
	print("SHOT ", nm, " t=", t)

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	if ps == null:
		print("NOSCENE")
		quit()
		return
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	var ap: AnimationPlayer = null
	for n in sc.find_children("*", "AnimationPlayer", true, false):
		ap = n
		break
	if ap == null:
		print("NOAP")
		quit()
		return
	print("AP ", ap.name)
	var names: Array = ap.get_animation_list()
	print("ANIMS ", names)
	for nm in names:
		var an: Animation = ap.get_animation(nm)
		if an == null:
			continue
		for ti in an.get_track_count():
			var tp := String(an.track_get_path(ti))
			if not tp.ends_with(":visible"):
				continue
			if not (tp.contains("wep0200") or tp.contains("em1000/head") or tp.contains("em1000/ev1001")):
				continue
			var kc := an.track_get_key_count(ti)
			var out := ""
			for k in kc:
				out += "%.2f:%s " % [an.track_get_key_time(ti, k), str(an.track_get_key_value(ti, k))]
			print("VIS ", tp, " keys=", kc, " ", out)
	ap.play("cuts" if names.has("cuts") else names[names.size()-1])
	await _shot(ap, 2.0, "f02")
	await _shot(ap, 20.0, "f20")
	await _shot(ap, 46.0, "f46")
	await _shot(ap, 24.5, "f245")
	await _shot(ap, 26.0, "f26")
	quit()
