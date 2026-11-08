extends SceneTree
## wep0200, the event model that shows up as the white sheet: what its visibility track on the
## AnimationPlayer says at 4.838 s, and where the node actually sits against Leon's hand bone.

const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const T := 4.838


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(640, 360)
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
	for i in 3:
		await process_frame
	var anim: Animation = ap.get_animation("cuts")
	print("V tracks=%d" % anim.get_track_count())
	for ti in anim.get_track_count():
		var p := String(anim.track_get_path(ti))
		if not (p.contains("wep0200") or p.contains("visible")):
			continue
		var kn: int = anim.track_get_key_count(ti)
		var ks: Array = []
		for k in kn:
			ks.append("%.2f=%s" % [anim.track_get_key_time(ti, k), str(anim.track_get_key_value(ti, k))])
		print("V %s type=%d keys=%d %s" % [p, anim.track_get_type(ti), kn, str(ks)])
	var att: Node = rn.find_child("attach_wep0200", true, false)
	if att != null:
		print("V attach node=%s class=%s xf=%s vis=%s" % [String(att.name), att.get_class(),
				str((att as Node3D).global_transform.origin), str(att.can_process())])
		if att is BoneAttachment3D:
			var ba: BoneAttachment3D = att
			print("V bone idx=%d name=%s" % [ba.bone_idx, String(ba.bone_name)])
		for c in att.get_children():
			if c is MeshInstance3D:
				var mi: MeshInstance3D = c
				var b: AABB = mi.global_transform * mi.get_aabb()
				print("V mesh=%s skin=%s vis=%s aabb y=%.2f..%.2f x=%.2f..%.2f z=%.2f..%.2f" % [
						String(mi.name), str(mi.skin != null), str(mi.visible),
						b.position.y, b.position.y + b.size.y,
						b.position.x, b.position.x + b.size.x,
						b.position.z, b.position.z + b.size.z])
				print("V   origin=%s" % str(mi.global_transform.origin))
	var sk: Skeleton3D = rn.find_child("Skeleton3D", true, false)
	if sk != null and att is BoneAttachment3D:
		var bi: int = (att as BoneAttachment3D).bone_idx
		print("V bone world=%s rest=%s" % [str(sk.global_transform * sk.get_bone_global_pose(bi).origin),
				str(sk.get_bone_rest(bi).origin)])
		for bn in ["Bip01 R Hand", "R Hand"]:
			for i in sk.get_bone_count():
				if String(sk.get_bone_name(i)).to_lower().contains("r hand"):
					print("V hand bone %d %s world=%s" % [i, String(sk.get_bone_name(i)),
							str(sk.global_transform * sk.get_bone_global_pose(i).origin)])
					break
			break
	quit()
