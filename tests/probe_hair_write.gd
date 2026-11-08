extends SceneTree
## What does the solver actually write into the hair bones? For every link it prints the angle
## between the rest axis (PenClothSet's Normal, the bone -> child direction) and the current chain
## direction, and the angle of the pose rotation that ends up on the bone. If the pose angle is
## zero for every bone, the chain result is never written back and the fringe simply stays where
## the bind pose put it, whatever the solver computes.
const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls):
		return n
	for c in n.get_children():
		var r: Node = _find(c, cls)
		if r != null:
			return r
	return null


func _go() -> void:
	root.size = Vector2i(640, 360)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	await process_frame
	var ap: AnimationPlayer = _find(world, "AnimationPlayer") as AnimationPlayer
	var st: Array = [world]
	var hair: Node = null
	while not st.is_empty():
		var n: Node = st.pop_back()
		if n.name == "HairPendulum":
			hair = n
		for c in n.get_children():
			st.append(c)
	if hair == null or ap == null:
		print("A no hair=%s no anim=%s" % [str(hair == null), str(ap == null)])
		quit()
		return
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	ap.seek(8.0, true)
	for i in 40:
		await process_frame
	var skel: Skeleton3D = hair.skel
	var links: Array = hair.links
	var UP: Array = hair.UP
	print("A links=%d" % links.size())
	for i in links.size():
		var e: Dictionary = links[i]
		var b: int = int(e["bone"])
		var ax: Vector3 = e["axis"]
		var q: Quaternion = skel.get_bone_pose_rotation(b)
		var cur := Vector3.DOWN
		var p: int = int(UP[i])
		if p >= 0:
			cur = (links[p] as Dictionary)["pos"] - (e["pos"] as Vector3)
		else:
			cur = (e["pos"] as Vector3) - skel.get_bone_global_pose(b).origin / 0.001
		var ang := 0.0
		if cur.length() > 0.0001 and ax.length() > 0.0001:
			ang = rad_to_deg(ax.normalized().angle_to(cur.normalized()))
		print("A i=%02d bone=%d axis_angle=%.1f pose_deg=%.1f" % [i, b, ang, rad_to_deg(q.get_angle())])
	print("A done")
	quit()
