extends SceneTree
## The same frame with the room left out: if Leon shows up against the sky, the room geometry was
## between him and the cut camera, and the import is fine.
const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/litev/"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var anchors := {
		"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
		"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"anchors": anchors})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	cam.current = true
	cam.environment = Environment.new()
	(cam.environment as Environment).background_mode = Environment.BG_COLOR
	(cam.environment as Environment).background_color = Color(0.12, 0.14, 0.18)
	(cam.environment as Environment).ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	(cam.environment as Environment).ambient_light_color = Color(1, 1, 1)
	(cam.environment as Environment).ambient_light_energy = 1.0
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	for t in [2.0, 4.97]:
		ap.seek(t, true)
		for i in 25:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%snoroom_%.2f.png" % [OUT, t])
		print("N saved %.2f cam=(%.2f,%.2f,%.2f)" % [t, cam.global_position.x,
				cam.global_position.y, cam.global_position.z])
	quit()
