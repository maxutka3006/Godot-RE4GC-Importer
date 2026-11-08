extends SceneTree
## Which bones are Leon's eyes? The head bone (64) carries no rotation track at all, so the head
## tilt comes from the spine; the earlier "our eyes are tilted 7.7 deg" came from guessed offsets
## (±32 mm), not from bones. Print every bone near the front of the head in head-local
## millimetres and its projected pixel, so the eye line can be measured on real points.
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	if not ev.get("ok", true):
		print("E build failed %s" % str(ev.get("error", "")))
		quit()
		return
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = null
	var sk: Skeleton3D = null
	var cam: Camera3D = null
	var stack: Array = [world]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is AnimationPlayer and ap == null:
			ap = n
		if n is Camera3D and (n as Camera3D).current and cam == null:
			cam = n
		if n is Skeleton3D and (sk == null or (n as Skeleton3D).get_bone_count() > sk.get_bone_count()):
			sk = n
		for c in n.get_children():
			stack.append(c)
	if sk == null or cam == null or ap == null:
		print("E missing sk=%s cam=%s ap=%s" % [str(sk != null), str(cam != null), str(ap != null)])
		quit()
		return
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	ap.seek(8.0, true)
	for i in 6:
		await process_frame
	var head: Transform3D = sk.get_bone_global_pose(64)
	var hi: Transform3D = head.affine_inverse()
	print("E bones=%d cam_fov=%.2f" % [sk.get_bone_count(), cam.fov])
	for b in sk.get_bone_count():
		var g: Vector3 = sk.get_bone_global_pose(b).origin
		var hl: Vector3 = hi * g * 1000.0
		if absf(hl.x) < 90.0 and absf(hl.y) < 70.0 and hl.z > 10.0 and hl.z < 150.0:
			var px: Vector2 = cam.unproject_position(g)
			print("E bone=%d hl=(%.0f %.0f %.0f) px=(%.1f %.1f)" % [b, hl.x, hl.y, hl.z, px.x, px.y])
	print("E done")
	quit()
