extends SceneTree
## The last second of the second cut with Godot shadow maps on the room's LIT lights. The same
## second already exists without shadows (frames/s5av, built by render_5s_av.gd), so this pass only
## has to turn the shadows on and shoot the same 30 frames.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/sh2/on/"
const FPS := 29.97
const F0 := 116
const F1 := 145


func _initialize() -> void:
	_go()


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
	var by_type := {}
	var lights: Array = []
	for l in rn.find_children("*", "Light3D", true, false):
		lights.append(l)
		var tn := "other"
		if l is DirectionalLight3D:
			tn = "directional"
		elif l is OmniLight3D:
			tn = "omni"
		elif l is SpotLight3D:
			tn = "spot"
		var k: String = tn
		by_type[k] = int(by_type.get(k, 0)) + 1
		print("C light %-16s %-12s e=%.2f" % [String(l.name), tn, l.light_energy])
	print("C lights=%d %s" % [lights.size(), str(by_type)])
	for l in lights:
		l.shadow_enabled = true
		l.shadow_bias = 0.05
		l.shadow_normal_bias = 2.0
	for i in 3:
		await process_frame
	for f in range(F0, F1 + 1):
		ap.seek(float(f) / FPS, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		print("C f=%d want=%.4f got=%.4f" % [f, float(f) / FPS, ap.current_animation_position])
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "r%04d.png" % f)
	print("C done")
	quit()
