extends SceneTree
## Leon's fringe at 7.50 s of the event, three gravity pulls, the event's own camera.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/hair75/"
const T := 7.50


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(960, 540)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true})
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
	ap.seek(T, true)
	ap.pause()
	for i in 6:
		await process_frame
	print("H t=%.2f cam=%s current=%s" % [T, str(cam.global_position), str(cam.current)])
	var hairs: Array = []
	for n in rn.find_children("*", "", true, false):
		var sc = n.get_script()
		if sc != null and String(sc.resource_path).find("Re4Hair") >= 0:
			hairs.append(n)
	print("H hair nodes=%d" % hairs.size())
	for gv in [1.0, 0.15, 0.0]:
		ap.seek(T, true)
		for h in hairs:
			h.set("gravity_scale", gv)
		for i in 45:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "h75_g%.1f.png" % gv)
		print("SHOT h75_g%.1f" % gv)
	quit()
