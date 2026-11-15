extends SceneTree
## Cut 1 frame 0 of r120s00, event only over a procedural sky. The reference frame the reader sent
## at 1:40 is the first frame of cut 1 (cut 0 ends at 19.02 s), so the comparison has to start here,
## not at frame 5. The room is left out on purpose: the question is where the car and the camera sit
## relative to each other, and the forest only hides the answer.

const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const OUT := "/home/user/workspace/frames/r120cut1"
const CUT1_START := 19.0


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	we.environment = env
	world.add_child(we)

	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "texrender": false, "sound": false})
	print("F ok=", ev.get("ok", false))
	for e in imp.errors:
		print("F err ", e)
	var rn: Node3D = ev["root"]
	world.add_child(rn)

	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	if ap == null or cam == null:
		print("F no player or camera")
		quit()
		return
	ap.play("cuts")
	ap.speed_scale = 0.0
	ap.seek(CUT1_START, true)
	ap.speed_scale = 0.0
	await process_frame
	cam.current = true
	await RenderingServer.frame_post_draw

	print("F cam pos=", cam.global_position.snapped(Vector3(0.01, 0.01, 0.01)),
			" rot=", cam.global_rotation_degrees.snapped(Vector3(0.1, 0.1, 0.1)))
	var chars: Node3D = rn.find_child("Characters", true, false)
	var car: Node3D = chars.get_node_or_null("obm1a00") if chars != null else null
	if car != null:
		var d: float = cam.global_position.distance_to(car.global_position)
		print("F car=", car.global_position.snapped(Vector3(0.01, 0.01, 0.01)), " d=", snappedf(d, 0.01))
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + "/cut1_f0000_ev.png")
	print("F shot")
	quit()
