extends SceneTree

var sc: Node
var sk: Skeleton3D

func _shot(ap: AnimationPlayer, t: float, nm: String) -> void:
	ap.seek(t, true)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png("res://../frames/coat_%s.png" % nm)
	print("SHOT %s t=%.1f" % [nm, t])

func _angles(tag: String) -> void:
	var out := []
	for b in [86, 90, 100, 105, 109]:
		var r: Quaternion = sk.get_bone_pose_rotation(b)
		out.append("b%d=%.1f" % [b, rad_to_deg(r.get_angle())])
	print("ANG %s %s" % [tag, " ".join(out)])

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	if ps == null:
		print("NOSCENE"); quit(); return
	sc = ps.instantiate()
	root.add_child(sc)
	var pl = sc.get_node_or_null("Characters/pl0000")
	sk = pl.get_node_or_null("Skeleton3D")
	print("COATNODE ", pl.get_node_or_null("CoatPendulum") != null)
	var ap: AnimationPlayer = sc.get_node("AnimationPlayer")
	ap.play("cuts")
	for pair in [[2.6, "26on"], [8.0, "80on"]]:
		await _shot(ap, pair[0], pair[1])
	await _shot(ap, 8.0, "80on")
	_angles("with")

	# same frames with the solver gone: the coat bones have no channels, so they sit at rest
	var n = pl.get_node_or_null("CoatPendulum")
	if n != null:
		n.queue_free()
		await process_frame
	sk.reset_bone_poses()
	for pair in [[2.6, "26off"], [8.0, "80off"]]:
		await _shot(ap, pair[0], pair[1])
	_angles("without")
	quit()
