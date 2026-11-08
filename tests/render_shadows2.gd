extends SceneTree
## The last second of the second cut twice: with the room's LIT lights shading only (what the
## importer has always done, and what the game itself does) and with Godot shadow maps enabled on
## those same lights. The scene is built once; the second pass only flips shadow_enabled, so the
## difference on the frames is the shadows and nothing else.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/sh2/"
const FPS := 29.97


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT + "off/")
	DirAccess.make_dir_recursive_absolute(OUT + "on/")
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
	# cut boundaries live as markers "cut<start frame>_<name>" on the whole-event animation
	var cuts: Array = []
	var anim: Animation = ap.get_animation("cuts")
	for i in anim.get_marker_count():
		var nm: String = String(anim.get_marker_name(i))
		if nm.begins_with("cut"):
			cuts.append({"t": anim.get_marker_time(i), "name": nm})
	cuts.sort_custom(func(a, b): return a["t"] < b["t"])
	for c in cuts:
		print("C %s at %.4f s" % [c["name"], c["t"]])
	var a_t: float = cuts[1]["t"]
	var b_t: float = cuts[2]["t"] if cuts.size() > 2 else anim.length
	print("C second cut %.4f .. %.4f s" % [a_t, b_t])
	var f0: int = int(ceil((b_t - 1.0) * FPS))
	var f1: int = int(floor(b_t * FPS)) - 1
	print("C frames %d..%d" % [f0, f1])
	# the room's own lights, by type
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
		by_type[tn] = int(by_type.get(tn, 0)) + 1
	print("C lights=%d %s" % [lights.size(), str(by_type)])
	await _shoot(ap, f0, f1, OUT + "off/", false)
	for l in lights:
		if String(l.name).begins_with("L"):
			l.shadow_enabled = true
			l.shadow_bias = 0.05
			l.shadow_normal_bias = 2.0
	for i in 3:
		await process_frame
	await _shoot(ap, f0, f1, OUT + "on/", true)
	print("C done")
	quit()


func _shoot(ap: AnimationPlayer, f0: int, f1: int, dir: String, tag: bool) -> void:
	for f in range(f0, f1 + 1):
		ap.seek(float(f) / FPS, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		if f == f0 or f % 10 == 0:
			print("C %s f=%d want=%.4f got=%.4f" % ["on" if tag else "off", f,
					float(f) / FPS, ap.current_animation_position])
		var img: Image = root.get_texture().get_image()
		img.save_png(dir + "r%04d.png" % f)
