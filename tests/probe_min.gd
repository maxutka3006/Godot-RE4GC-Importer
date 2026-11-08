extends SceneTree
## Minimal case, no importer involved: does an AnimationPlayer drive a Skeleton3D bone through
## "bones/<i>/rotation" at all, which track type works, and does a paused seek apply?


func _initialize() -> void:
	_go()


func _go() -> void:
	var holder := Node3D.new()
	holder.name = "Holder"
	root.add_child(holder)
	var sk := Skeleton3D.new()
	sk.name = "Skeleton3D"
	holder.add_child(sk)
	sk.add_bone("a")
	sk.add_bone("b")
	sk.set_bone_parent(1, 0)
	sk.set_bone_rest(0, Transform3D())
	sk.set_bone_rest(1, Transform3D(Basis(), Vector3(0, 0.5, 0)))
	var ap := AnimationPlayer.new()
	ap.name = "AP"
	holder.add_child(ap)
	ap.root_node = NodePath("..")
	var a := Animation.new()
	a.length = 2.0
	var q := Quaternion(Vector3.RIGHT, 1.0)
	var t1 := a.add_track(Animation.TYPE_ROTATION_3D)
	a.track_set_path(t1, ^"Skeleton3D:bones/1/rotation")
	a.rotation_track_insert_key(t1, 0.0, Quaternion())
	a.rotation_track_insert_key(t1, 2.0, q)
	var t2 := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t2, ^"Skeleton3D:bones/0/rotation")
	a.track_insert_key(t2, 0.0, Quaternion())
	a.track_insert_key(t2, 2.0, Quaternion(Vector3.UP, 0.5))
	var lib := AnimationLibrary.new()
	lib.add_animation("probe", a)
	ap.add_animation_library("", lib)
	ap.play("probe")
	await process_frame
	await process_frame
	ap.seek(2.0, true)
	await process_frame
	print("M playing=%s pos=%.2f" % [str(ap.is_playing()), ap.current_animation_position])
	print("M rot_track bone1 dot=%.3f ang=%.1f" % [
			sk.get_bone_pose_rotation(1).dot(q), rad_to_deg(sk.get_bone_pose_rotation(1).get_angle())])
	print("M value_track bone0 ang=%.1f" % rad_to_deg(sk.get_bone_pose_rotation(0).get_angle()))
	sk.set("bones/1/rotation", Quaternion())
	ap.pause()
	ap.seek(0.5, true)
	await process_frame
	print("M paused seek bone1 ang=%.1f pos=%.2f" % [
			rad_to_deg(sk.get_bone_pose_rotation(1).get_angle()), ap.current_animation_position])
	quit()
