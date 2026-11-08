extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var r: Dictionary = EI.new().build_event_scene("res://../re4data/Evd/r100s03.evd", {"characters": true})
	var root: Node3D = r["root"]
	get_root().add_child(root)
	var player: AnimationPlayer = r["player"]
	player.play("cuts")
	player.seek(0.0, true)
	await process_frame
	await process_frame
	var cam: Camera3D = root.get_node("Camera3D")
	var cp := cam.global_position
	var fwd := -cam.global_transform.basis.z
	print("cam=%.2f,%.2f,%.2f fwd=%.2f,%.2f,%.2f fov=%.1f" % [cp.x, cp.y, cp.z, fwd.x, fwd.y, fwd.z, cam.fov])
	var ch: Node3D = root.get_node("Characters/pl0000")
	var sk: Skeleton3D = ch.get_node("Skeleton3D")
	var lo := 1e9
	var hi := -1e9
	var lo_name := ""
	for i in sk.get_bone_count():
		var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(i).origin
		var a: float = rad_to_deg(fwd.angle_to(p - cp))
		if p.y < lo:
			lo = p.y
			lo_name = sk.get_bone_name(i)
		hi = maxf(hi, p.y)
		if i < 6:
			print("  REST %3d %-12s rest=%s pose_pos=%s pose_rot=%s" % [i, sk.get_bone_name(i),
					str(sk.get_bone_rest(i).origin.snapped(Vector3(0.01,0.01,0.01))),
					str(sk.get_bone_pose_position(i).snapped(Vector3(0.01,0.01,0.01))),
					str(sk.get_bone_pose_rotation(i).get_euler().snapped(Vector3(0.01,0.01,0.01)))])
		if i < 6 or a < 25.0:
			print("  bone %3d %-12s y=%.2f d=%.2f ang=%.0f" % [i, sk.get_bone_name(i), p.y, (p - cp).length(), a])
	print("lowest %s y=%.2f highest y=%.2f" % [lo_name, lo, hi])
	quit(0)
