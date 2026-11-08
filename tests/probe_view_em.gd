extends SceneTree
## The Ganado at 4.94 s, twice: where the model matrix puts him and where the room anchor put him.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/em/"


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "face_morphs": false,
			"hair": true, "coat": false, "filters": false, "sound": false, "weapon": true,
			"holster": false, "room": false, "lights": false,
			"anchors": EI.event_anchors("r100s03")})
	if not res.get("ok", false):
		print("E fail ", res.get("error", ""))
		return
	var rn: Node3D = res["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	var room: Node3D = rr["root"]
	rn.add_child(room)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	ap.seek(4.94, true)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + "a_matrix.png")
	var em: Node3D = rn.find_child("em1000", true, false)
	if em != null:
		em.position = Vector3(-79.116, 0.86, -38.890)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT + "b_anchor.png")
		print("E em moved to anchor")
	print("E saved")
	quit()
