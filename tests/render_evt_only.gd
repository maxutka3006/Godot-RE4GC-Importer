extends SceneTree
## Same event and camera, but without the room: is the player drawn here?

const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(640, 360)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var anchors := {
		"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
		"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "anchors": anchors})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var pl: AnimationPlayer = ev["player"]
	pl.play("cuts")
	var cam: Camera3D = rn.get_node("Camera3D")
	cam.current = true
	pl.seek(0.0, true)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + "evt_only0000.png")
	print("SHOT evt_only0000")
	quit()
