extends SceneTree

## The holster strap is opt-in, so the built scene has no node for it. This probe attaches the
## solver by hand on the imported skeleton and drives it with the real event animation to check
## that the two links exist and that the chain stays finite and inside its 0.1 rad limit.

func _initialize() -> void:
	var sc: Node = load("res://imported/r100s03_cuts.tscn").instantiate()
	root.add_child(sc)
	var pl: Node = sc.get_node("Characters/pl0000")
	var sk: Skeleton3D = pl.get_node("Skeleton3D")
	var hs: Script = load("res://re4/Re4Holster.gd")
	var n = hs.attach(pl, sk)
	print("HOL node=%s" % [n != null])
	if n == null:
		quit()
		return
	n.process_mode = Node.PROCESS_MODE_DISABLED
	print("HOL links=%d bones=%s %s" % [n.links.size(), sk.get_bone_name(29), sk.get_bone_name(30)])
	var ap: AnimationPlayer = sc.get_node("AnimationPlayer")
	ap.play("cuts")
	var worst := 0.0
	var nan := 0
	for f in 100:
		ap.advance(1.0 / 30.0)
		n._process(1.0 / 30.0)
		for i in n.links.size():
			var b: int = int(n.links[i]["bone"])
			var a: float = rad_to_deg(sk.get_bone_pose_rotation(b).get_angle())
			if not is_finite(a):
				nan += 1
			if a > worst:
				worst = a
	print("HOL solved worst=%.1f deg nan=%d" % [worst, nan])
	quit()
