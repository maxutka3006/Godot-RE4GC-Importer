extends SceneTree
## Does the Ganado lean? Prints, for both characters, the node rotation and the skeleton-space
## rotation of the root bone and of the spine, so a tilt in the tracks is told apart from a tilt
## the node transform adds.
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const FPS := 29.97
const TIMES := [0.0, 2.0, 4.8]


func _initialize() -> void:
	_go()


func _deg(v: Vector3) -> String:
	return "(%.1f,%.1f,%.1f)" % [v.x, v.y, v.z]


func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	imp.fps = FPS
	imp.unit_scale = 0.001
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "face_morphs": false,
			"hair": false, "coat": false, "filters": false, "sound": false, "weapon": false,
			"holster": false, "room": false, "lights": false,
			"anchors": EI.event_anchors("r100s03")})
	if not res.get("ok", false):
		print("L fail ", res.get("error", ""))
		return
	var rn: Node3D = res["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	for t in TIMES:
		ap.seek(float(t), true)
		for i in 2:
			await process_frame
		for nm in ["pl0000", "em1000"]:
			var n: Node3D = rn.find_child(nm, true, false)
			if n == null:
				continue
			var sk: Skeleton3D = n.find_child("Skeleton3D", true, false)
			var b0: Basis = sk.get_bone_global_pose(0).basis
			var b40: Basis = sk.get_bone_global_pose(40).basis
			var world40: Basis = sk.global_transform.basis * b40
			var top := -1
			var best := -1e9
			for bi in sk.get_bone_count():
				var gy: float = (sk.global_transform * sk.get_bone_global_pose(bi).origin).y
				if gy > best:
					best = gy
					top = bi
			var p0: Vector3 = sk.global_transform * sk.get_bone_global_pose(0).origin
			var pt: Vector3 = sk.global_transform * sk.get_bone_global_pose(top).origin
			var d := pt - p0
			var tilt: float = rad_to_deg(atan2(Vector2(d.x, d.z).length(), d.y))
			print("T t=%.2f %s top=%d dy=%.3f hd=%.3f tilt=%.1f" % [float(t), nm, top, d.y,
					Vector2(d.x, d.z).length(), tilt])
			# experiment: conjugate each posed rotation by the bone's rest basis
			for bi in sk.get_bone_count():
				var rq: Quaternion = sk.get_bone_pose_rotation(bi)
				if rq.is_equal_approx(Quaternion.IDENTITY):
					continue
				var rb: Basis = sk.get_bone_rest(bi).basis
				sk.set_bone_pose_rotation(bi, (rb * Basis(rq) * rb.inverse()).get_rotation_quaternion())
			var q0: Vector3 = sk.global_transform * sk.get_bone_global_pose(0).origin
			var qt: Vector3 = sk.global_transform * sk.get_bone_global_pose(top).origin
			var dq := qt - q0
			print("W t=%.2f %s conjugated tilt=%.1f dy=%.3f" % [float(t), nm,
					rad_to_deg(atan2(Vector2(dq.x, dq.z).length(), dq.y)), dq.y])
			print("L t=%.2f %s node_rot=%s b0=%s b40=%s world40=%s pos=%s" % [float(t), nm,
					_deg(n.rotation_degrees), _deg(b0.get_euler() * 180.0 / PI),
					_deg(b40.get_euler() * 180.0 / PI),
					_deg(world40.get_euler() * 180.0 / PI),
					"(%.3f,%.3f,%.3f)" % [n.position.x, n.position.y, n.position.z]])
	print("L done")
	quit()
