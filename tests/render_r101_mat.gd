extends SceneTree
## r101 with the material pass: the soft shadow cards are blended instead of drawn opaque, and a part
## with its own alpha reference now gets the cut even without a separate mask texture.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"
const OUT := "/home/user/workspace/frames/r101mat/"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var st: Dictionary = SL.load_stage(PATH)
	var t0 := Time.get_ticks_msec()
	var res: Dictionary = RS.build(st, {"textures": true, "sat_ground": true,
			"sat_ground_slopes": true, "sat_ground_tile": 8.0})
	var ms := Time.get_ticks_msec() - t0
	var root: Node3D = res.root
	get_root().add_child(root)
	var s: Dictionary = res.stats
	print("M ok=%s tris=%d placed=%d err=%d build=%dms" % [res.ok, int(s.triangles),
			int(s.placed), (s.errors as Array).size(), ms])
	var shadow := 0
	var blended := 0
	var scissor := 0
	var opaque := 0
	for mi in _all(root):
		if mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var m: Material = mi.get_surface_override_material(si)
			if m == null:
				m = mi.mesh.surface_get_material(si)
			if m is BaseMaterial3D and String((m as BaseMaterial3D).resource_name).begins_with("shadow"):
				shadow += 1
			if m is BaseMaterial3D:
				match (m as BaseMaterial3D).transparency:
					BaseMaterial3D.TRANSPARENCY_ALPHA:
						blended += 1
					BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
						scissor += 1
					_:
						opaque += 1
	print("M surfaces shadow=%d blended=%d scissor=%d opaque=%d" % [shadow, blended, scissor, opaque])
	_lights(root)
	var cam := Camera3D.new()
	get_root().add_child(cam)
	cam.fov = 70.0
	cam.current = true
	var shots := [
		["m1_iso", Vector3(30.0, 22.0, 30.0), Vector3(0.0, 3.0, 0.0)],
		["m2_church", Vector3(-8.0, 6.0, 22.0), Vector3(-0.3, 7.0, 0.0)],
		["m3_leon", Vector3(-9.7, 2.6, 7.0), Vector3(0.0, 1.6, -6.0)],
		["m4_ground", Vector3(6.0, 1.8, 14.0), Vector3(-2.0, 1.0, -2.0)],
	]
	for sh in shots:
		cam.global_position = sh[1]
		var look: Vector3 = sh[2]
		cam.look_at(look, Vector3(0.0, 0.0, -1.0) if absf((look - sh[1]).normalized().y) > 0.99 else Vector3.UP)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img := get_root().get_texture().get_image()
		img.save_png(OUT + str(sh[0]) + ".png")
		print("R shot %s" % sh[0])
	print("M done")
	quit()


func _all(n: Node) -> Array:
	var out := []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out += _all(c)
	return out


func _lights(_root: Node3D) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -58.0, 0.0)
	sun.light_energy = 1.1
	sun.shadow_enabled = false
	get_root().add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.10, 0.42, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.58, 0.62)
	e.ambient_light_energy = 0.75
	env.environment = e
	get_root().add_child(env)
