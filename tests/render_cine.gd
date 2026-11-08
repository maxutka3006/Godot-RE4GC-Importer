extends SceneTree
## Cinesco framing: the same moments twice — the plain angle and fov x 0.7522 (cinesco.cpp:78).
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/cine/"
const TIMES := [0.0, 8.0, 21.05, 22.05, 39.5]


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
	for t in TIMES:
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
	await _shot("cine", true)
	print("F done")
	quit()
