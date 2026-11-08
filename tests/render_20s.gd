extends SceneTree
## 20 seconds of r100s03 from 20.0 s (cuts 8..14 counted from one), no depth of field, so the
## model visibility itself can be judged. Prints the root bone of both characters every second:
## a bone at the origin means the model is not being driven yet (the pop-in seen in cuts 7 and 8).

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/s20/"
const START := 20.0
const N := 600


func _initialize() -> void:
	_go()


func _bone(n: Node) -> Vector3:
	var sk: Node = n.find_child("Skeleton3D", true, false) if n != null else null
	if sk == null:
		return Vector3.ZERO
	return sk.global_transform * sk.get_bone_pose_position(0)


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(960, 540)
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
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var holder: Node = rn.find_child("Characters", true, false)
	var leon: Node3D = holder.get_node_or_null("pl0000")
	var em: Node3D = holder.get_node_or_null("em1000")
	ap.play("cuts")
	ap.seek(START, true)
	for i in 4:
		await process_frame
	print("S start=%.2f leon=%s em=%s" % [START, str(leon != null), str(em != null)])
	for f in N:
		ap.seek(START + float(f) / 30.0, true)
		await process_frame
		await process_frame
		if f % 30 == 0:
			var lp := _bone(leon)
			var ep := _bone(em)
			print("V t=%.2f cam=%s leon=%s em=%s" % [START + float(f) / 30.0,
					str(cam.global_position), str(lp), str(ep)])
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "s%04d.png" % f)
	print("S frames=%d" % N)
	quit()
