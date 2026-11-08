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
	var ap: AnimationPlayer = sc.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var wp: Node3D = sc.get_node_or_null("Characters/pl0000/Skeleton3D/attach_wep0200/wep0200") as Node3D
	print("WEP found=", wp != null)
	var an: Animation = ap.get_animation("cuts")
	for i in an.get_track_count():
		if String(an.track_get_path(i)).contains("wep"):
			var t := String(an.track_get_path(i))
			var n := an.track_get_key_count(i)
			var ks := ""
			for k in n:
				ks += "%.2f:%s " % [an.track_get_key_time(i, k), str(an.track_get_key_value(i, k))]
			print("TRACK ", t, " keys=", n, " ", ks)
	ap.play("cuts")
	for t in [0.5, 2.0, 6.0, 10.0, 26.0, 33.0, 44.0, 46.0]:
		ap.seek(t, true)
		print("VIS t=%.1f visible=%s" % [t, str(wp.visible)])
	await _shot(ap, 2.0, "w02")
	await _shot(ap, 6.0, "w06")
	await _shot(ap, 26.0, "w26")
	await _shot(ap, 44.0, "w44")
	quit()
