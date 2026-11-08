extends SceneTree
## Where the fringe actually sits: the rest pose of links 65..85 and the four leonHairAt spheres,
## both in the head bone's own frame (x right, y up, z forward of the skull), in millimetres.
const EI = preload("res://re4/EvdImporter.gd")
const HS = preload("res://re4/Re4Hair.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(640, 360)
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var hair: Node = rn.find_child("HairPendulum", true, false)
	if hair == null:
		print("R no hair")
		quit()
		return
	var sk: Skeleton3D = hair.skel
	var head: Transform3D = sk.get_bone_global_rest(64)
	var hi := head.affine_inverse()
	print("R head_bone=%d rest_origin=%s" % [64, str(head.origin)])
	print("R head_axis x=%s y=%s z=%s" % [str(head.basis.x), str(head.basis.y), str(head.basis.z)])
	for i in [0, 4, 8, 12, 16, 20]:
		var b: int = 65 + i
		var rp: Vector3 = hi * sk.get_bone_global_rest(b).origin * 1000.0
		print("R rest link=%02d bone=%d hl=(%.0f, %.0f, %.0f)" % [i, b, rp.x, rp.y, rp.z])
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	ap.seek(8.0, true)
	for i in 6:
		await process_frame
	var at: Transform3D = sk.get_bone_global_pose(4)
	var hp: Transform3D = sk.get_bone_global_pose(64)
	var hip := hp.affine_inverse()
	print("R posed head=%s part4=%s" % [str(hp.origin), str(at.origin)])
	for k in HS.AT_R.size():
		var c: Vector3 = at.origin + at.basis * (HS.AT_OFS[k] as Vector3)
		var cl: Vector3 = hip * c * 1000.0
		print("R sphere %d hl=(%.0f, %.0f, %.0f) r=%.0f" % [k, cl.x, cl.y, cl.z, float(HS.AT_R[k])])
	for i in [0, 4, 8, 12, 16, 20]:
		var e: Dictionary = hair.links[i]
		var p: Vector3 = hip * (hp.origin + (e["pos"] as Vector3) * 0.001 -
				hp.origin) * 1000.0
		var w: Vector3 = hip * (e["pos"] as Vector3 * 0.001) * 1000.0
		print("R sim  link=%02d hl=(%.0f, %.0f, %.0f) raw=(%.0f, %.0f, %.0f)" % [i, w.x, w.y, w.z,
				p.x, p.y, p.z])
	quit()
