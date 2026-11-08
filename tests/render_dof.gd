extends SceneTree
## 39.00..41.00 s of r100s03 (cuts 13..16), where a close-up of the Ganado shows the game's depth
## of field. Rendered twice: with the cut's LIT focus as CameraAttributesPractical, and without.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/dof/"
const F0 := 1164      # 38.839 s: cut 13 starts
const F1 := 1230      # 41.04 s: inside cut 16


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(960, 540)
	for on in [true, false]:
		await _run(on)
	print("D done")
	quit()


func _run(dof_on: bool) -> void:
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": dof_on})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	ap.play("cuts")
	ap.seek(float(F0) / 30.0, true)
	for i in 4:
		await process_frame
	ap.pause()
	var a = cam.attributes
	print("D on=%s near=%.2f far=%.2f amt=%.2f" % [str(dof_on),
			a.dof_blur_near_distance if a != null else -1.0,
			a.dof_blur_far_distance if a != null else -1.0,
			a.dof_blur_amount if a != null else -1.0])
	var tag := "dof_on" if dof_on else "dof_off"
	for f in range(F0, F1):
		ap.seek(float(f) / 30.0, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "%s_%04d.png" % [tag, f])
	print("D %s frames=%d" % [tag, F1 - F0])
	world.queue_free()
	await process_frame
