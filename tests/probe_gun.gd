extends SceneTree

func _shot(ap: AnimationPlayer, gun: Node3D, t: float, nm: String) -> void:
	ap.seek(t, true)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png("res://../frames/%s.png" % nm)
	var t3: Transform3D = gun.transform if gun != null else Transform3D.IDENTITY
	print("SHOT %s t=%.1f vis=%s pos=(%.3f,%.3f,%.3f)" % [nm, t, str(gun.visible if gun != null else false),
			t3.origin.x, t3.origin.y, t3.origin.z])


func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	if ps == null:
		print("NOSCENE")
		quit()
		return
	var sc = ps.instantiate()
	root.add_child(sc)
	var ap: AnimationPlayer = null
	for n in sc.find_children("*", "AnimationPlayer", true, false):
		ap = n
		break
	if ap == null:
		print("NOAP")
		quit()
		return
	var gun: Node3D = sc.get_node_or_null("Characters/pl0000/Skeleton3D/attach_wep0200/wep0200")
	print("GUN ", "found" if gun != null else "missing")
	if gun != null:
		print("GUN local pos=", gun.position, " rot=", gun.rotation_degrees)
		for c in gun.get_children():
			print("GUN child ", c.name, " ", c.get_class())
	ap.play("cuts")
	await _shot(ap, gun, 2.0, "g02")
	await _shot(ap, gun, 8.0, "g08")
	await _shot(ap, gun, 26.0, "g26")
	await _shot(ap, gun, 42.0, "g42")
	await _shot(ap, gun, 44.0, "g44")
	quit()
