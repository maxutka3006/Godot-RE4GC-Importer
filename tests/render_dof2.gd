extends SceneTree
## Cut 8 (24.124 s, the Ganado turns to Leon) and cut 14 (39.406 s, the axe swing) with the depth of
## field of the cut's light environment: three variants per frame — the importer's own attributes
## ("auto"), no blur at all ("off"), and a labelled stand-in ("stand") carrying the only focus value
## the room LIT holds (set 10: near, 1.53 m, level 2), because the event's own etc/s03_NNN.lit files
## are not on disk.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")
const FLT = preload("res://re4/Re4Filter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/dof2/"
const FPS := 29.97


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(960, 540)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": true})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var rc: Dictionary = imp.read_cuts(EVD)
	var cuts: Array = rc.get("cuts", [])
	var off := CameraAttributesPractical.new()
	var envs: Array = FLT.room_envs(ROOM)
	var stand: CameraAttributesPractical = FLT.attributes_of(envs[10])
	print("F stand near=%s d=%.2f amt=%.3f" % [str(stand.dof_blur_near_enabled),
			stand.dof_blur_near_distance, stand.dof_blur_amount])
	ap.play("cuts")
	ap.pause()
	for spec in [[8, 0.5], [8, 1.5], [14, 0.05], [14, 0.5], [14, 0.94]]:
		var ci: int = spec[0]
		var st: int = int((cuts[ci] as Dictionary).get("start", 0))
		var fr: int = int(round(float(st) + float(spec[1]) * FPS))
		var t: float = float(fr) / FPS
		ap.seek(t, true)
		await process_frame
		await process_frame
		var auto_a: CameraAttributesPractical = cam.attributes
		print("F cut %d f=%d near=%s d=%.2f amt=%.3f" % [ci, fr, str(auto_a.dof_blur_near_enabled),
				auto_a.dof_blur_near_distance, auto_a.dof_blur_amount])
		var hard := CameraAttributesPractical.new()
		hard.dof_blur_near_enabled = true
		hard.dof_blur_near_distance = 6.0
		hard.dof_blur_near_transition = 0.5
		hard.dof_blur_amount = 1.0
		for tag in ["auto", "off", "stand", "hard"]:
			if tag == "off":
				cam.attributes = off
			elif tag == "stand":
				cam.attributes = stand
			elif tag == "hard":
				cam.attributes = hard
			await process_frame
			await RenderingServer.frame_post_draw
			var rb: CameraAttributesPractical = cam.attributes
			print("F %s near=%s d=%.2f amt=%.2f" % [tag, str(rb.dof_blur_near_enabled),
					rb.dof_blur_near_distance, rb.dof_blur_amount])
			var img: Image = root.get_texture().get_image()
			img.save_png(OUT + "c%02d_%04d_%s.png" % [ci, fr, tag])
	print("F done")
	quit()
