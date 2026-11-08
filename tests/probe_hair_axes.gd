extends SceneTree
## Rest axes of the ten strand roots: how wide they fan out in the head's frame. If they are all
## nearly the same direction the fringe loses its parting before the solver even runs.
const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(320, 180)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var hair: Node = rn.find_child("HairPendulum", true, false)
	if hair == null:
		print("A no hair")
		quit()
		return
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	ap.seek(2.0, true)
	for i in 4:
		await process_frame
	var sk: Skeleton3D = hair.skel
	var head: Basis = sk.get_bone_global_pose(64).basis.orthonormalized()
	var fwd: Vector3 = head.z
	var axes: Array = []
	for i in hair.links.size():
		if int(hair.UP[i]) < 0:
			var a: Vector3 = (hair.links[i]["axis"] as Vector3).normalized()
			axes.append(a)
			print("A root=%02d bone=%d axis=(%.2f, %.2f, %.2f) down=%.0f fwd=%.0f" % [
				i, int(hair.links[i]["bone"]), a.x, a.y, a.z,
				rad_to_deg(a.angle_to(Vector3.DOWN)), rad_to_deg(a.angle_to(fwd))])
	var mx := 0.0
	for i in axes.size():
		for j in range(i + 1, axes.size()):
			mx = maxf(mx, rad_to_deg((axes[i] as Vector3).angle_to(axes[j] as Vector3)))
	print("A strands=%d max_pair_angle=%.1f" % [axes.size(), mx])
	quit()
