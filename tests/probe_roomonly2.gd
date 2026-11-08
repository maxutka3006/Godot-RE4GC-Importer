extends SceneTree
## Is the black wedge geometry or just an unlit surface? The same 0.00 s frame, three light setups.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/roomonly2/"


func _initialize() -> void:
	_go()


func _shot(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")
	print("R shot %s" % name)


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": false, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	ap.seek(0.0, true)
	await _shot("base")

	var sun: DirectionalLight3D = world.find_child("Sun", true, false)
	sun.shadow_enabled = false
	await _shot("noshadow")

	var we: WorldEnvironment = world.find_child("WorldEnvironment", true, false)
	we.environment.ambient_light_energy = 4.0
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(1, 1, 1)
	await _shot("ambient4")

	sun.shadow_enabled = true
	await _shot("ambient_and_shadow")
	print("R done")
	quit(0)
