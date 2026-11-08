extends SceneTree
## The rigged model import, rendered: em10.drs entry 440 posed by three of its own motions at three
## moments each, and how far the bones actually travel between those moments.
const P = preload("res://re4/RE4BinaryParser.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const TP = preload("res://re4/TplTexture.gd")
const PG = preload("res://addons/re4_importer/plugin.gd")

const DRS := "/home/user/workspace/re4data/em/em10.drs"
const OUT := "/home/user/workspace/frames/manim/"


func _initialize() -> void:
	_run()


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
	var bones: int = (m.get("heads", []) as Array).size()
	var motions: Array = PG.model_motions(DRS, bones)
	var r: Dictionary = PG.build_rig(m, TP.palette_textures(tpl), motions, "Model_em10")
	print("R ok=%s bones=%d anims=%d" % [r.get("ok", false), int(r.get("bones", 0)), int(r.get("animations", 0))])
	var root: Node3D = r["root"]
	var skel: Skeleton3D = root.get_node("Skeleton3D")
	var player: AnimationPlayer = root.get_node("AnimationPlayer")

	var world := Node3D.new()
	get_root().add_child(world)
	world.add_child(root)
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

	# the first motion that actually drives a good part of the skeleton
	var pick := ""
	for mo in motions:
		var an0: Animation = player.get_animation("re4/" + String(mo["name"]))
		if an0 != null and an0.get_track_count() >= 20:
			pick = String(mo["name"])
			break
	print("R pick=%s" % pick)
	var an: Animation = player.get_animation("re4/" + pick)
	print("R len=%.3f tracks=%d" % [an.length, an.get_track_count()])
	player.play("re4/" + pick)
	for i in 3:
		var t: float = an.length * (0.0 if i == 0 else (0.5 if i == 1 else 0.95))
		player.seek(t, true)
		await process_frame
		await process_frame
		var total := 0.0
		var moved := 0
		for b in skel.get_bone_count():
			var q: Quaternion = skel.get_bone_pose_rotation(b)
			var a: float = q.get_angle()
			total += a
			if a > 0.02:
				moved += 1
		print("R t=%.2f sum_deg=%.1f moved=%d/%d" % [t, rad_to_deg(total), moved, skel.get_bone_count()])
		var img: Image = get_root().get_viewport().get_texture().get_image()
		img.save_png(OUT + "t_%d.png" % i)
	print("R done")
	quit()
