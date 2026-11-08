extends SceneTree
## First frame of r100s03 with the location: the EVD carries Leon and the camera, r100.das carries
## the house he stands in. Same wiring as render_20s_av.gd, only three frames around t=0.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/s03b/"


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
	print("A stage ok=%s meshes=%d" % [str(rr.get("ok", false)),
			(rr.get("root") as Node3D).find_children("*", "MeshInstance3D", true, false).size()])
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	print("A cam=%s ap=%s" % [str(cam.global_position), str(ap != null)])
	ap.play("cuts")
	for f in [0, 150, 300]:
		ap.seek(float(f) / 30.0, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "f%04d.png" % f)
		print("A shot f%04d cam=%s" % [f, str(cam.global_position)])
	print("A done")
	quit()
