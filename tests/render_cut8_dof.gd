extends SceneTree
## The 8th cut (counted from one) at 21.05 and 22.05 s with the cut's own light environment. The
## importer reads etc/s03_007.lit straight out of the .evd now, and Filter01SetParam_CamZ turns its
## FocusZ into 1.59 m, near mode, level 6. Each frame is rendered twice: with those attributes and
## with none, so the difference is the game's own depth of field and nothing else.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/dof8evd/"
const FPS := 29.97
const FRAMES := [631, 661]


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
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
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	for f in FRAMES:
		ap.seek(float(f) / FPS, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var a: CameraAttributesPractical = cam.attributes
		if a != null:
			print("D f=%d near=%s d=%.2f tr=%.2f amount=%.2f far=%s" % [f,
					str(a.dof_blur_near_enabled), a.dof_blur_near_distance,
					a.dof_blur_near_transition, a.dof_blur_amount,
					str(a.dof_blur_far_enabled)])
		else:
			print("D f=%d attrs=null" % f)
		root.get_texture().get_image().save_png(OUT + "c08_%04d_evd.png" % f)
		cam.attributes = null
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT + "c08_%04d_off.png" % f)
	print("D done")
	quit()
