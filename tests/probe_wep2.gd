extends SceneTree
## Why does wep0200 (the paper) hang in the air far from Leon's hand? Is the BoneAttachment3D
## bound at all, which bone does it follow, where do the hand bones sit and where does the paper
## land on screen at 4.838 s.

const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const T := 4.838


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	ap.seek(T, true)
	for i in 4:
		await process_frame

	var pl: Node3D = rn.find_child("pl0000", true, false)
	var sk: Skeleton3D = null
	if pl != null:
		for c in pl.find_children("*", "Skeleton3D", true, false):
			var s: Skeleton3D = c
			print("P skel=%s bones=%d parent=%s" % [String(s.name), s.get_bone_count(),
					String(s.get_parent().name)])
			if s.get_bone_count() > 50:
				sk = s
	if sk == null:
		print("P no leon skeleton")
		quit()
		return
	print("P skel_gt o=%s" % str(sk.global_transform.origin))
	for i in sk.get_bone_count():
		var n := String(sk.get_bone_name(i))
		var ln := n.to_lower()
		if ln.contains("hand") or ln.contains("wrist"):
			print("P b%d %s world=%s" % [i, n, str(sk.global_transform * sk.get_bone_global_pose(i).origin)])
	var att: BoneAttachment3D = rn.find_child("attach_wep0200", true, false)
	if att != null:
		print("P att parent=%s class=%s" % [String(att.get_parent().name), att.get_parent().get_class()])
		print("P att idx=%d name=%s" % [att.bone_idx, att.bone_name])
		print("P att gt=%s" % str(att.global_transform.origin))
		print("P att bone_world=%s" % str(sk.global_transform * sk.get_bone_global_pose(att.bone_idx).origin))
		for c in att.get_children():
			if c is MeshInstance3D:
				var mi: MeshInstance3D = c
				var b: AABB = mi.global_transform * mi.get_aabb()
				print("P mesh=%s vis=%s gt=%s" % [String(mi.name), str(mi.visible),
						str(mi.global_transform.origin)])
				print("P aabb c=%s size=%s" % [str(b.get_center()), str(b.size)])
				var cams: Array = rn.find_children("*", "Camera3D", true, false)
				print("P cams=%d" % cams.size())
				if cams.size() > 0:
					var cam: Camera3D = cams[0]
					print("P cam o=%s fov=%.2f" % [str(cam.global_transform.origin), cam.fov])
					print("P screen=%s" % str(cam.unproject_position(b.get_center())))
					for i in sk.get_bone_count():
						var n := String(sk.get_bone_name(i))
						if n.to_lower().contains("hand"):
							var hp: Vector3 = sk.global_transform * sk.get_bone_global_pose(i).origin
							print("P hand_screen %s %s dist=%.2f" % [n,
									str(cam.unproject_position(hp)), hp.distance_to(b.get_center())])
	quit()
