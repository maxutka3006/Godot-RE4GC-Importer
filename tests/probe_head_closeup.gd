extends SceneTree
## Close-up of Leon's head in the real room: the event scene, the r100 stage and the room lights.
## First the event camera on the close-up cut (22.00 / 22.50 s), then a dedicated head camera
## placed in front of the face so the fringe reads at full size.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/headclose/"
const TIMES := [22.0, 22.5]
const HEAD_T := 22.0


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
	var hair: Node = rn.find_child("HairPendulum", true, false)
	print("R hair=%s" % str(hair != null))
	var evcam: Camera3D = rn.find_child("Camera3D", true, false)
	print("R cam=%s" % str(evcam != null))
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	for t in TIMES:
		ap.seek(t, true)
		for i in 28:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "ev_%04d.png" % int(round(t * 100)))
		print("R shot ev t=%.2f fov=%.2f" % [t, evcam.fov if evcam else -1.0])
	# dedicated head camera
	ap.seek(HEAD_T, true)
	for i in 28:
		await process_frame
	var skel: Skeleton3D = _find_skel(rn)
	print("R skel=%s bones=%d" % [str(skel != null), skel.get_bone_count() if skel else -1])
	if skel == null:
		print("R no skeleton")
		quit()
		return
	var hb: int = 64
	var origin: Vector3 = skel.global_transform * skel.get_bone_global_pose(hb).origin
	var basis: Basis = skel.global_transform.basis * skel.get_bone_global_pose(hb).basis
	var up: Vector3 = basis.y.normalized()
	var fwd: Vector3 = -basis.z.normalized()
	# face direction: whichever horizontal axis points away from the body root
	var rootpos: Vector3 = skel.global_transform.origin
	var side: Vector3 = basis.x.normalized()
	if (rootpos - origin).dot(fwd) > 0.0:
		fwd = -fwd
	print("R head=%v fwd=%v up=%v side=%v" % [origin, fwd, up, side])
	var cam := Camera3D.new()
	cam.fov = 32.0
	cam.near = 0.01
	world.add_child(cam)
	cam.global_position = origin + fwd * 0.55 + up * 0.02 + side * 0.10
	cam.look_at(origin + up * 0.03, up)
	cam.make_current()
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var ci: Image = root.get_texture().get_image()
	ci.save_png(OUT + "head_%04d.png" % int(round(HEAD_T * 100)))
	print("R shot head t=%.2f" % HEAD_T)
	print("R done")
	quit()


func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var r := _find_skel(c)
		if r != null:
			return r
	return null
