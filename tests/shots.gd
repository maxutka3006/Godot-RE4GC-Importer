extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const RL := preload("res://re4/Re4Light.gd")


func _initialize() -> void:
	_run()


func _run() -> void:
	var r: Dictionary = EI.new().build_event_scene("res://../re4data/Evd/r100s03.evd",
			{"characters": true})
	if not r.get("ok", false):
		print("FAIL ", r.get("error", ""))
		quit(1)
		return
	var root: Node3D = r["root"]
	RL.add(root)
	get_root().add_child(root)
	var player: AnimationPlayer = r["player"]
	player.play("cuts")
	print("length %.3f" % player.get_animation("cuts").length)
	for t in [0.0, 2.0, 6.0, 12.0, 20.0, 30.0, 40.0, 47.0]:
		player.seek(float(t), true)
		await process_frame
		await RenderingServer.frame_post_draw
		var img := get_root().get_texture().get_image()
		var p := "/home/user/workspace/frames/shot_%05.1f.png" % float(t)
		img.save_png(p)
		print("shot ", p)
	quit(0)
