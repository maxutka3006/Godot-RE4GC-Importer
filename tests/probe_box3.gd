extends SceneTree
## Per time: camera, Leon root, his head bone and the weapon attachment, all in world space.

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node = ps.instantiate()
	root.add_child(sc)
	var pl: AnimationPlayer = sc.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = sc.find_child("Camera3D", true, false)
	var leon: Node3D = sc.find_child("pl0000", true, false)
	var wep: Node3D = sc.find_child("attach_wep0200", true, false)
	var skel: Skeleton3D = leon.find_child("Skeleton3D", true, false)
	pl.play("cuts")
	for t in [0.0, 1.6, 2.6, 3.6, 4.9]:
		pl.seek(t, true)
		await process_frame
		await process_frame
		var hi := skel.find_bone("parts_002")
		var head: Vector3 = skel.global_transform * skel.get_bone_global_pose(hi).origin
		print("t=%.1f cam=%s leon=%s head=%s wep=%s d_cam_head=%.1f" % [t,
			str(cam.global_position.snapped(Vector3.ONE * 0.01)),
			str(leon.global_position.snapped(Vector3.ONE * 0.01)),
			str(head.snapped(Vector3.ONE * 0.01)),
			str(wep.global_position.snapped(Vector3.ONE * 0.01)),
			cam.global_position.distance_to(head)])
	quit(0)
