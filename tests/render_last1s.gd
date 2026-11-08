extends SceneTree
## The last second of the second cut with the room's LIT lights and their shadows — the same clip as
## frames/sh2/lit_shadows_1s.mp4, re-shot after the late-prop visibility fix. Shadows are switched on
## before the first seek so the shadow shaders compile once, on the opening frame.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/vis2/"
const FPS := 29.97
const F0 := 116
const F1 := 145


func _initialize() -> void:
	_go()


func _prog(s: String) -> void:
	var f := FileAccess.open("/home/user/workspace/vis2_progress.txt", FileAccess.READ_WRITE)
	if f == null:
		f = FileAccess.open("/home/user/workspace/vis2_progress.txt", FileAccess.WRITE)
	f.seek_end()
	f.store_line(s)
	f.close()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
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
	for i in 4:
		await process_frame
	for l in rn.find_children("*", "Light3D", true, false):
		if String(l.name).begins_with("L"):
			l.shadow_enabled = true
			l.shadow_bias = 0.05
			l.shadow_normal_bias = 2.0
	_prog("scene built")
	ap.seek(float(F0) / FPS, true)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	_prog("first frame ready")
	for f in range(F0, F1 + 1):
		ap.seek(float(f) / FPS, true)
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "r%04d.png" % f)
		_prog("f=%d" % f)
	_prog("done got=%.4f" % ap.current_animation_position)
	quit()
