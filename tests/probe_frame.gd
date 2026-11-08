extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")

func _initialize() -> void:
	var r: Dictionary = EI.new().build_event_scene("res://../re4data/Evd/r100s03.evd", {"characters": true})
	var root: Node3D = r["root"]
	RL_light(root)
	get_root().add_child(root)
	var player: AnimationPlayer = r["player"]
	player.play("cuts")
	for n in root.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).extra_cull_margin = 500.0
	await process_frame
	for f in [0, 20]:
		player.seek(float(f) / 30.0, true)
		await process_frame
		await process_frame
		var img: Image = get_root().get_texture().get_image()
		img.save_png("/home/user/workspace/frames/s%02d.png" % f)
		print("saved %d" % f)
	quit(0)

func RL_light(root: Node3D) -> void:
	var RL = load("res://re4/Re4Light.gd")
	RL.add(root)
