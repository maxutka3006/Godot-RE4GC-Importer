extends SceneTree
## Head pose against the eye line: how far the head is pitched and where the fringe tip lands
## relative to the eyes on screen. The game's 4th cut shows a clear eye line; if our head is
## pitched further forward the fringe drops onto the eyelid without any solver involvement.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const T := 8.0


func _initialize() -> void:
	_go()


func _leon_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		var s := n as Skeleton3D
		if s.get_bone_count() > 65:
			return s
	for c in n.get_children():
		var r := _leon_skel(c)
		if r != null:
			return r
	return null


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": false, "lights": true, "fog": false, "etc": false, "collision": false,
			"block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	ap.seek(T, true)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	print("H cam=%s fov=%.2f" % [str(cam != null), cam.fov if cam else -1.0])
	var sk := _leon_skel(rn)
	if sk == null:
		print("H no skeleton")
		quit()
		return
	var gb: Transform3D = sk.get_bone_global_pose(64)
	var e: Vector3 = gb.basis.get_euler()
	print("H head pitch=%.2f yaw=%.2f roll=%.2f" % [rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z)])
	print("H head_up=%s forward=%s" % [str(gb.basis.y), str(-gb.basis.z)])
	# the eyes sit about 3.2 cm apart, 1.8 cm below the head bone origin and 2.0 cm forward
	var eye_l: Vector2 = cam.unproject_position(gb.origin + gb.basis * Vector3(-0.032, -0.018, 0.020))
	var eye_r: Vector2 = cam.unproject_position(gb.origin + gb.basis * Vector3(0.032, -0.018, 0.020))
	print("H eye_l=(%.1f, %.1f) eye_r=(%.1f, %.1f) spread=%.1f" % [eye_l.x, eye_l.y, eye_r.x, eye_r.y, eye_l.distance_to(eye_r)])
	var hair: Node = rn.find_child("HairPendulum", true, false)
	if hair == null:
		print("H no hair")
		quit()
		return
	var best_d := 1e9
	var best_q := Vector2.ZERO
	for l in hair.links:
		var wp: Vector3 = (l as Dictionary)["pos"] * 0.001
		var q: Vector2 = cam.unproject_position(wp)
		var d: float = q.distance_to(eye_l)
		if d < best_d:
			best_d = d
			best_q = q
	print("H fringe_tip=(%.1f, %.1f) to_eye_l=%.1f px, above_eye=%.1f px" % [best_q.x, best_q.y, best_d, eye_l.y - best_q.y])
	quit()
