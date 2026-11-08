extends SceneTree
## The very first frame of r100s03 (cut 1), with the room and no depth of field.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/first/"
const N := 3


func _initialize() -> void:
	_go()


func _bone(n: Node) -> Vector3:
	var sk: Node = n.find_child("Skeleton3D", true, false) if n != null else null
	if sk == null:
		return Vector3.ZERO
	return sk.global_transform * sk.get_bone_pose_position(0)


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
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var holder: Node = rn.find_child("Characters", true, false)
	var leon: Node3D = holder.get_node_or_null("pl0000")
	var em: Node3D = holder.get_node_or_null("em1000")
	ap.play("cuts")
	ap.seek(0.0, true)
	for i in 4:
		await process_frame
	print("F len=%.4f anim=%s" % [ap.current_animation_length, str(ap.current_animation)])
	print("F total_frames=%d" % roundi(ap.current_animation_length * 29.97))
	for f in N:
		ap.seek(float(f) / 30.0, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		print("F f=%d t=%.4f cam=%s leon=%s em=%s" % [f, float(f) / 30.0,
				str(cam.global_position), str(_bone(leon)), str(_bone(em))])
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "f%04d.png" % f)
	print("F done")
	quit()
