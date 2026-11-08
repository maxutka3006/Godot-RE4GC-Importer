extends SceneTree
## Cut 8 counted from one — cut[7] in the file, which starts at 20.554 s. Rendered at half a
## second and a second and a half into it, four variants per frame: "auto" (the importer's own
## attributes), "off" (no blur), "stand" (the room LIT set 10: near, 1.53 m, level 2) and "hard"
## (near 6 m at full strength, a labelled control).

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")
const FLT = preload("res://re4/Re4Filter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/dof8/"
const FPS := 29.97


func _initialize() -> void:
	_go()


func _bone0(n: Node) -> Vector3:
	var sk: Skeleton3D = n.find_child("Skeleton3D", true, false)
	if sk == null:
		return Vector3.ZERO
	var t: Transform3D = sk.global_transform * sk.get_bone_global_pose(0)
	return t.origin


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(960, 540)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": true})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var rc: Dictionary = imp.read_cuts(EVD)
	var cuts: Array = rc.get("cuts", [])
	var off := CameraAttributesPractical.new()
	var envs: Array = FLT.room_envs(ROOM)
	var stand: CameraAttributesPractical = FLT.attributes_of(envs[10])
	ap.play("cuts")
	ap.pause()
	var pl: Node3D = rn.find_child("pl0000", true, false)
	var em: Node3D = rn.find_child("em1000", true, false)
	for spec in [[7, 0.5], [7, 1.5]]:
		var ci: int = spec[0]
		var st: int = int((cuts[ci] as Dictionary).get("start", 0))
		var fr: int = int(round(float(st) + float(spec[1]) * FPS))
		var t: float = float(fr) / FPS
		ap.seek(t, true)
		await process_frame
		await process_frame
		var cp: Vector3 = cam.global_position
		var fwd: Vector3 = -cam.global_transform.basis.z
		var bp: Vector3 = _bone0(pl) if pl != null else Vector3.ZERO
		var be: Vector3 = _bone0(em) if em != null else Vector3.ZERO
		var dp: float = cp.distance_to(bp)
		var de: float = cp.distance_to(be)
		var ap_ang: float = rad_to_deg(fwd.angle_to(bp - cp))
		var ae: float = rad_to_deg(fwd.angle_to(be - cp))
		print("K cut=%d f=%d leon d=%.2f ang=%.1f em d=%.2f ang=%.1f" % [ci, fr, dp, ap_ang, de, ae])
		var hard := CameraAttributesPractical.new()
		hard.dof_blur_near_enabled = true
		hard.dof_blur_near_distance = 6.0
		hard.dof_blur_near_transition = 0.5
		hard.dof_blur_amount = 1.0
		var ref := CameraAttributesPractical.new()
		ref.dof_blur_near_enabled = true
		ref.dof_blur_near_distance = 2.2
		ref.dof_blur_near_transition = 0.5
		ref.dof_blur_amount = 0.45
		for tag in ["auto", "off", "stand", "hard", "ref"]:
			if tag == "off":
				cam.attributes = off
			elif tag == "stand":
				cam.attributes = stand
			elif tag == "hard":
				cam.attributes = hard
			elif tag == "ref":
				cam.attributes = ref
			await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			img.save_png(OUT + "c%02d_%04d_%s.png" % [ci, fr, tag])
	print("K done")
	quit()
