extends SceneTree
## The LAST frame of the 8th cut (20.533..24.100 s, 107 frames), which is the close-up: the event
## camera on frame 106 (t = 24.0667 s), then a dedicated head camera on the same frame, with the
## room and its lights so the fringe is lit the way the cut lights it.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/headclose/"
const T_LAST := 24.0667
const T_MID := 22.3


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
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": false, "lights": true, "fog": false, "etc": false, "collision": false,
			"block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var evcam: Camera3D = rn.find_child("Camera3D", true, false)
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	for t in [T_MID, T_LAST]:
		ap.seek(t, true)
		for i in 30:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "ev_%05d.png" % int(round(t * 1000.0)))
		print("R shot ev t=%.4f fov=%.3f" % [t, evcam.fov if evcam else -1.0])
	# head camera on the last frame
	ap.seek(T_LAST, true)
	for i in 30:
		await process_frame
	var skel: Skeleton3D = _find_skel(rn)
	if skel == null:
		print("R no skeleton")
		quit()
		return
	var hb: int = 64
	var origin: Vector3 = skel.global_transform * skel.get_bone_global_pose(hb).origin
	var basis: Basis = skel.global_transform.basis * skel.get_bone_global_pose(hb).basis
	var up: Vector3 = basis.y.normalized()
	var fwd: Vector3 = -basis.z.normalized()
	var side: Vector3 = basis.x.normalized()
	if (skel.global_transform.origin - origin).dot(fwd) > 0.0:
		fwd = -fwd
	print("R head=%v fwd=%v up=%v" % [origin, fwd, up])
	var cam := Camera3D.new()
	cam.fov = 32.0
	cam.near = 0.01
	world.add_child(cam)
	cam.global_position = origin + fwd * 0.52 + up * 0.03 + side * 0.09
	cam.look_at(origin + up * 0.02, up)
	cam.make_current()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var ci: Image = root.get_texture().get_image()
	ci.save_png(OUT + "head_last.png")
	print("R shot head t=%.4f" % T_LAST)
	print("R done")
	quit()


func _find_skel(n: Node) -> Skeleton3D:
	## Leon is the big one: 119 bones. Hits are the 34-bone and 1-bone skeletons.
	var best: Skeleton3D = null
	var stack: Array = [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is Skeleton3D:
			var sk: Skeleton3D = cur
			if best == null or sk.get_bone_count() > best.get_bone_count():
				best = sk
		for c in cur.get_children():
			stack.append(c)
	return best
