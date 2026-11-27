extends SceneTree
## Is the stretched arm the animation's doing or the skin binding's? The same rig rendered three ways:
## no player at all (pure rest pose), player present but stopped, and player playing its first motion.
const P = preload("res://re4/RE4BinaryParser.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const TP = preload("res://re4/TplTexture.gd")
const RC = preload("res://re4/Re4Character.gd")
const PG = preload("res://addons/re4_importer/plugin.gd")

const DRS := "/home/user/workspace/re4data/em/em10.drs"
const OUT := "/home/user/workspace/frames/manim/"


func _initialize() -> void:
	_run()


func _shot(_world: Node3D, _cam: Camera3D, name: String) -> void:
	await process_frame
	await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	img.save_png(OUT + name + ".png")


func _run() -> void:
	var c: Dictionary = P.open_container(DRS)
	var bin := PackedByteArray()
	var tpl := PackedByteArray()
	for e in c.get("entries", []):
		if int(e.index) == 440 and String(e.tag) == "BIN":
			bin = e.data
		elif int(e.index) == 441 and String(e.tag) == "TPL":
			tpl = e.data
	var m: Dictionary = MB.parse(bin)
	var texs: Array = TP.palette_textures(tpl)
	var world := Node3D.new()
	get_root().add_child(world)
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.05, 3.4)
	cam.look_at(Vector3(0.0, 0.95, 0.0))
	cam.fov = 42.0
	world.add_child(cam)
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 38.0, 0.0)
	sun.light_energy = 1.5
	world.add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.17, 0.19)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.58, 0.62)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)

	# 1) no AnimationPlayer at all
	var r1: Dictionary = RC.build(m, null, "rest_only", texs, {"animate": false})
	print("S r1 ok=%s bones=%d" % [r1.get("ok", false), int(r1.get("bones", 0))])
	var root1: Node3D = r1["root"]
	world.add_child(root1)
	await _shot(world, cam, "a_rest")
	world.remove_child(root1)
	root1.free()

	# 2) player present, nothing playing
	var bones: int = (m.get("heads", []) as Array).size()
	var motions: Array = PG.model_motions(DRS, bones)
	var r2: Dictionary = PG.build_rig(m, texs, motions, "rigged")
	var root2: Node3D = r2["root"]
	world.add_child(root2)
	var player: AnimationPlayer = root2.get_node("AnimationPlayer")
	player.stop()
	var skel: Skeleton3D = root2.get_node("Skeleton3D")
	print("S r2 anims=%d playing=%s" % [int(r2.get("animations", 0)), player.is_playing()])
	await _shot(world, cam, "b_stopped")
	# 3) playing its first motion at t=0
	player.play("re4/mot_001")
	player.seek(0.0, true)
	await _shot(world, cam, "c_playing")
	# how far each bone's pose is from the rest, to see which bones the motion moves
	var far := []
	for b in skel.get_bone_count():
		var q: Quaternion = skel.get_bone_pose_rotation(b)
		if q.get_angle() > 0.02:
			far.append("%d:%.0f" % [b, rad_to_deg(q.get_angle())])
	print("S posed=%s" % ", ".join(far))
	print("S done")
	quit()
