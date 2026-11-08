extends SceneTree
## The 8th cut (22.05 s) and the start of the scene (2.00 s) twice: with the raw Fovy as Godot's
## vertical fov, and with the GameCube framing, where the camera keeps its width and gets the 4:3
## horizontal angle — the same left-to-right content the original shows.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/fov/"


func _initialize() -> void:
	_go()


func _shot(tag: String, gc: bool) -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false, "fov_gc": gc})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": false, "lights": true, "fog": false, "etc": false, "collision": false,
			"block": -1})
	rn.add_child(rr["root"])
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	for t in [2.0, 22.05]:
		ap.seek(t, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		print("F %s t=%.2f keep=%d fov=%.2f" % [tag, t, cam.keep_aspect, cam.fov])
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "%s_%04d.png" % [tag, int(round(t * 100))])
	world.queue_free()
	await process_frame


func _go() -> void:
	await process_frame
	await _shot("plain", false)
	await _shot("gc", true)
	print("F done")
	quit()
