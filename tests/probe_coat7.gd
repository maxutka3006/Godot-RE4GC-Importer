extends SceneTree

## Deviation of the solved coat from the animated pose, on one scene copy that reads the bones
## and one that keeps the animation untouched. The solver node in a scene built by a script
## starts with a null skeleton, so it is primed by hand here, exactly as _ready does it.

func _ready_scene() -> Array:
	var sc: Node = load("res://imported/r100s03_cuts.tscn").instantiate()
	root.add_child(sc)
	var coat = sc.get_node("Characters/pl0000/CoatPendulum")
	coat.process_mode = Node.PROCESS_MODE_DISABLED
	var sk: Skeleton3D = sc.get_node("Characters/pl0000/Skeleton3D")
	if coat.get("skel") == null:
		coat.set("skel", sk)
		coat.prepare()
	return [sc, coat, sk]


func _initialize() -> void:
	var a: Array = _ready_scene()
	var b: Array = _ready_scene()
	var coat = a[1]
	var sk_a: Skeleton3D = a[2]
	var sk_b: Skeleton3D = b[2]
	# the second copy must keep the animation only
	var cb = b[1]
	cb.set_process(false)
	var ap_a: AnimationPlayer = a[0].get_node("AnimationPlayer")
	var ap_b: AnimationPlayer = b[0].get_node("AnimationPlayer")
	ap_a.play("cuts")
	ap_b.play("cuts")
	var worst := 0.0
	var wb := -1
	var nan := 0
	for f in 100:
		ap_a.advance(1.0 / 30.0)
		ap_b.advance(1.0 / 30.0)
		coat._process(1.0 / 30.0)
		for i in coat.links.size():
			var bone: int = int(coat.links[i]["bone"])
			var ga: Vector3 = sk_a.get_bone_global_pose(bone).origin
			if not ga.is_finite():
				nan += 1
			var da: Vector3 = (sk_a.get_bone_global_pose(bone).basis * Vector3.DOWN).normalized()
			var db: Vector3 = (sk_b.get_bone_global_pose(bone).basis * Vector3.DOWN).normalized()
			var ang: float = rad_to_deg(acos(clampf(da.dot(db), -1.0, 1.0)))
			if ang > worst:
				worst = ang
				wb = bone
	print("DEV links=%d worst=b%d %.1f deg nan=%d" % [coat.links.size(), wb, worst, nan])
	quit()
