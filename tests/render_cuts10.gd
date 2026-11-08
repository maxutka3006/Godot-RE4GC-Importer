extends SceneTree
## Ten seconds of r100s03 with the split cuts on, and nothing but a sky around it: no room, no LIT
## set, no fog. The cuts are stepped by hand through their own animations, which is exactly what
## the split gives: every cut counts from 0 s, so a frame at a seam belongs to one cut and never
## mixes the pose of the cut before it.
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/cuts10/"
const NF := 300
const FPS := 29.97


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.33, 0.47, 0.72)
	sm.sky_horizon_color = Color(0.78, 0.74, 0.66)
	sm.sky_curve = 0.15
	sm.ground_bottom_color = Color(0.17, 0.15, 0.13)
	sm.ground_horizon_color = Color(0.62, 0.60, 0.53)
	sm.sun_angle_max = 30.0
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-42.0, 38.0, 0.0)
	sun.light_energy = 1.6
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	world.add_child(sun)

	var imp = EI.new()
	imp.fps = FPS
	imp.unit_scale = 0.001
	var anchors: Dictionary = EI.event_anchors("r100s03")
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "face_morphs": true,
			"hair": true, "coat": false, "filters": false, "sound": false, "weapon": true,
			"holster": false, "room": false, "lights": false, "anchors": anchors,
			"split_cuts": true})
	if not res.get("ok", false):
		print("C fail ", res.get("error", ""))
		return
	var rn: Node3D = res["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	# the per-cut animations, in packet order; the single "cuts" track is not one of them
	var names: Array = []
	for nm in ap.get_animation_list():
		if String(nm).begins_with("cut") and not String(nm).begins_with("cuts"):
			names.append(String(nm))
	names.sort()
	var acc: Array = []
	var total := 0.0
	for nm in names:
		acc.append(total)
		total += ap.get_animation(nm).length
	print("C cuts=", names.size(), " total=%.3f" % total, " first=", names[0])
	if total < 10.0:
		print("C short: only %.3f s of cuts" % total)
	# a seam is where a frame of one cut would be blended with the next: report the three the
	# 10 s window crosses, so the numbers can be checked against the render
	for i in mini(3, acc.size()):
		if i > 0:
			print("C seam %d at %.3f s -> %s" % [i, acc[i], names[i]])
	var skel: Skeleton3D = null
	for c in rn.find_children("*", "Skeleton3D", true, false):
		if (c as Skeleton3D).get_bone_count() > 100:
			skel = c
			break
	for i in 6:
		await process_frame
	var last := -1
	for f in NF:
		var t: float = float(f) / FPS
		var ci := 0
		for i in range(names.size() - 1, -1, -1):
			if t >= float(acc[i]):
				ci = i
				break
		var local: float = t - float(acc[ci])
		var nm: String = String(names[ci])
		var a: Animation = ap.get_animation(nm)
		local = clampf(local, 0.0, maxf(a.length - 0.0001, 0.0))
		if ci != last:
			ap.play(nm)
			ap.pause()
			last = ci
		ap.seek(local, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "c%04d.png" % f)
		if f % 30 == 0:
			print("C f=", f, " t=%.3f" % t, " cut=", nm, " local=%.3f" % local)
	print("C done ", NF, " last_cut=", names[last], " skel=", skel != null)
	quit(0)
