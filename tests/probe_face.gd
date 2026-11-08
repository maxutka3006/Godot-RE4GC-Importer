extends SceneTree
## Which attached part is the dark band across the eyes / the blade behind the head: build the
## event twice, once with the named mesh hidden, and look at the same two moments.
const EI = preload("res://re4/EvdImporter.gd")
const RL := preload("res://re4/Re4Light.gd")


func _shot(hide: String, times: Array, tag: String) -> void:
	var r: Dictionary = EI.new().build_event_scene("res://../re4data/Evd/r100s03.evd", {"characters": true})
	var root: Node3D = r["root"]
	get_root().add_child(root)
	RL.add(root)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).extra_cull_margin = 500.0
		if hide != "" and String(n.name) == hide:
			(n as MeshInstance3D).visible = false
	var player: AnimationPlayer = r["player"]
	player.play("cuts")
	await process_frame
	for t in times:
		player.seek(float(t), true)
		await process_frame
		await process_frame
		var img: Image = get_root().get_texture().get_image()
		img.save_png("/home/user/workspace/frames/%s_%.1f.png" % [tag, float(t)])
		print("saved %s %.1f" % [tag, float(t)])
	get_root().remove_child(root)
	root.queue_free()
	await process_frame


func _initialize() -> void:
	await _shot("face", [2.6, 3.6], "hideface")
	await _shot("", [2.6, 3.6], "all")
	quit(0)
