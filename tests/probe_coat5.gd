extends SceneTree

## How far the solved coat moves away from the pose the animation asks for. Two copies of the
## same scene: one runs the pendulum solver, the other keeps the animated pose untouched, so
## the angle between a bone in both copies is exactly what the solver added.

func _initialize() -> void:
	var a: Node = load("res://imported/r100s03_cuts.tscn").instantiate()
	root.add_child(a)
	var b: Node = load("res://imported/r100s03_cuts.tscn").instantiate()
	root.add_child(b)
	var coat = a.get_node("Characters/pl0000/CoatPendulum")
	coat.process_mode = Node.PROCESS_MODE_DISABLED
	var other = b.get_node_or_null("Characters/pl0000/CoatPendulum")
	if other != null:
		other.process_mode = Node.PROCESS_MODE_DISABLED
	var sk_a: Skeleton3D = a.get_node("Characters/pl0000/Skeleton3D")
	var sk_b: Skeleton3D = b.get_node("Characters/pl0000/Skeleton3D")
	var ap_a: AnimationPlayer = a.get_node("AnimationPlayer")
	var ap_b: AnimationPlayer = b.get_node("AnimationPlayer")
	ap_a.play("cuts")
	ap_b.play("cuts")
	var worst := 0.0
	var wb := -1
	for f in 100:
		ap_a.advance(1.0 / 30.0)
		ap_b.advance(1.0 / 30.0)
		coat._process(1.0 / 30.0)
		for i in coat.links.size():
			var bone: int = int(coat.links[i]["bone"])
			var da: Vector3 = (sk_a.get_bone_global_pose(bone).basis * Vector3.DOWN).normalized()
			var db: Vector3 = (sk_b.get_bone_global_pose(bone).basis * Vector3.DOWN).normalized()
			var ang: float = rad_to_deg(acos(clampf(da.dot(db), -1.0, 1.0)))
			if ang > worst:
				worst = ang
				wb = bone
	print("DEV links=%d worst=b%d %.1f deg" % [coat.links.size(), wb, worst])
	quit()
