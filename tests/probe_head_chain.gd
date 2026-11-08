extends SceneTree
## Where does the head's extra roll come from: the head bone itself, the neck, or the body root?
## Prints the world "up" tilt of each bone in the chain and its own local rotation at 8.00 s.
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(640, 360)
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	if not ev.get("ok", true):
		print("C build failed %s" % str(ev.get("error", "")))
		quit()
		return
	world.add_child(ev["root"])
	var skel: Skeleton3D = null
	var ap: AnimationPlayer = null
	var stack: Array = [world]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is Skeleton3D and (n as Skeleton3D).get_bone_count() >= 100 and skel == null:
			skel = n
		if n is AnimationPlayer and ap == null:
			var a: AnimationPlayer = n
			if a.has_animation("cuts"):
				ap = a
		for c in n.get_children():
			stack.append(c)
	if skel == null or ap == null:
		print("C missing skel=%s ap=%s" % [str(skel), str(ap)])
		quit()
		return
	print("C skel=%d bones ap=%s" % [skel.get_bone_count(), str(ap.get_path())])
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	ap.seek(8.0, true)
	for i in 6:
		await process_frame
	for b in [0, 60, 61, 62, 63, 64]:
		var gb: Basis = skel.get_bone_global_pose(b).basis
		var up: Vector3 = gb.y.normalized()
		var roll: float = rad_to_deg(acos(clampf(up.y, -1.0, 1.0)))
		var loc: Quaternion = skel.get_bone_pose_rotation(b)
		var e: Vector3 = loc.get_euler()
		print("C bone=%02d roll=%.2f up=(%.3f %.3f %.3f) local_deg=(%.2f %.2f %.2f) angle=%.2f" % [
			b, roll, up.x, up.y, up.z,
			rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z), rad_to_deg(loc.get_angle())])
	print("C done")
	quit()
