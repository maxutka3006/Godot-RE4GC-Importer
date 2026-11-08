extends SceneTree
## Which bone is the right hand, and what part 10 really is.

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node = ps.instantiate()
	root.add_child(sc)
	var pl: AnimationPlayer = sc.find_child("AnimationPlayer", true, false)
	pl.play("cuts")
	pl.seek(2.6, true)
	await process_frame
	await process_frame
	var leon: Node3D = sc.find_child("pl0000", true, false)
	var skel: Skeleton3D = leon.find_child("Skeleton3D", true, false)
	var hand: Vector3 = Vector3.ZERO
	for c in leon.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if String(mi.name).begins_with("right") or String(mi.name) == "right hand":
			hand = (mi.global_transform * mi.get_aabb()).get_center()
	print("hand mesh centre=", hand.snapped(Vector3.ONE * 0.01))
	var best := -1
	var bd := 1e9
	for i in range(mini(24, skel.get_bone_count())):
		var p: Vector3 = (skel.global_transform * skel.get_bone_global_pose(i)).origin
		print("b %d %-10s %s d_hand=%.2f" % [i, skel.get_bone_name(i), str(p.snapped(Vector3.ONE * 0.01)),
			p.distance_to(hand)])
		if p.distance_to(hand) < bd:
			bd = p.distance_to(hand)
			best = i
	print("near=", best, " d=", snappedf(bd, 0.01))
	quit(0)
