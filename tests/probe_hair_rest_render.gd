extends SceneTree
## Is the fringe authored as a flat bob, or does the solver flatten it? Renders the same moments
## twice: with the pendulum chain running and with the model's own hair and no solver at all.
const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")
const RC = preload("res://re4/Re4Character.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/hair6/"
const TIMES := [2.0, 7.5, 8.0]


func _initialize() -> void:
	_go()


func _shot(world: Node3D, tag: String) -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	for t in TIMES:
		ap.seek(t, true)
		for i in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "%s_%04d.png" % [tag, int(round(t * 100))])
		print("H %s t=%.2f" % [tag, t])
	rn.queue_free()
	await process_frame


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	RC.use_hair = true
	await _shot(world, "sol")
	RC.use_hair = false
	await _shot(world, "rest")
	print("H done")
	quit()
