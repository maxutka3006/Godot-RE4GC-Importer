extends SceneTree
## Leon's fringe in the real room: the event scene, the r100 stage and the room lights together, so
## the hair is lit the way the cut lights it. Renders the start (2.00 s) and the 4th cut (8.00 s),
## giving the pendulum 28 frames after every seek so the chain settles before the shot.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/hairroom/"
const TIMES := [2.0, 8.0]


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
		img.save_png(OUT + "h_%04d.png" % int(round(t * 100)))
		print("R shot t=%.2f" % t)
	print("R done")
	quit()
