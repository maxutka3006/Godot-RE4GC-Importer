extends SceneTree
## Leon's head alone on a plain background, in four turns, then a face close-up with the hair cut
## and with the hair blended. The Ganado is dropped before the shot: `build_characters` leaves every
## model at the skeleton origin, so the second character would stand inside the first.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/head3/"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1024, 1024)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.34, 0.35, 0.37)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 1.0
	env.environment = e
	world.add_child(env)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-40, 35, 0)
	dl.light_energy = 1.1
	world.add_child(dl)

	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": true})
	if not res.get("ok", false):
		print("H fail %s" % String(res.get("error", "")))
		quit()
		return
	var rn: Node3D = res["root"]
	var keep: Node3D = null
	var names: Array = []
	for c in rn.get_children():
		names.append(String(c.name))
		if keep == null and String(c.name).begins_with("pl0000"):
			keep = c
	print("H characters=%s" % str(names))
	if keep == null:
		quit()
		return
	for c in rn.get_children():
		if c != keep:
			rn.remove_child(c)
	world.add_child(rn)
	for n in keep.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).visible = true

	var head: MeshInstance3D = null
	for n in keep.find_children("*", "MeshInstance3D", true, false):
		if String(n.name) == "head":
			head = n as MeshInstance3D
			break
	if head == null:
		print("H no head")
		quit()
		return
	await process_frame
	var box: AABB = head.get_aabb()
	var c: Vector3 = head.global_transform * box.get_center()
	var sz: Vector3 = box.size
	print("H head at %.3f,%.3f,%.3f size=%.3f,%.3f,%.3f surfaces=%d" % [c.x, c.y, c.z,
			sz.x, sz.y, sz.z, head.mesh.get_surface_count()])

	var cam := Camera3D.new()
	cam.fov = 20.0
	cam.current = true
	world.add_child(cam)
	var dist: float = maxf(sz.y, maxf(sz.x, sz.z)) * 3.2
	var angles := [0.0, 90.0, 180.0, 270.0]
	var tags := ["y000", "y090", "y180", "y270"]
	for i in angles.size():
		var a: float = deg_to_rad(angles[i])
		cam.global_position = c + Vector3(sin(a), 0.06, cos(a)) * dist
		cam.look_at(c, Vector3.UP)
		await _shot(tags[i])

	var face_c: Vector3 = c + Vector3(0.0, sz.y * 0.13, 0.0)
	var fd: float = dist * 0.55
	for i in angles.size():
		var a: float = deg_to_rad(angles[i])
		cam.global_position = face_c + Vector3(sin(a), 0.04, cos(a)) * fd
		cam.look_at(face_c, Vector3.UP)
		await _shot("face_" + tags[i])

	var n_changed := 0
	for n in keep.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if String(mi.name) != "hair":
			continue
		for si in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(si)
			if m == null:
				m = mi.mesh.surface_get_material(si)
			if m is BaseMaterial3D:
				(m as BaseMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				(m as BaseMaterial3D).depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				n_changed += 1
	print("H hair blended surfaces=%d" % n_changed)
	cam.global_position = face_c + Vector3(0.0, 0.04, 1.0) * fd
	cam.look_at(face_c, Vector3.UP)
	await _shot("face_blend")
	print("H done")


func _shot(tag: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var p := OUT + tag + ".png"
	var err := img.save_png(p)
	print("H %s err=%d %dx%d" % [tag, err, img.get_width(), img.get_height()])
