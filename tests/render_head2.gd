extends SceneTree
## Leon's head, close up, taken from the event scene with its cuts applied. `build_characters`
## alone leaves every model at the skeleton origin - the place lives in the cut's own motion
## track - so two characters built that way stand on one spot and the shot frames both. Here the
## animation is played and seeked first, then the head is looked up under pl0000 by name.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/head2"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.17, 0.19)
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
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	if not ev.get("ok", false):
		print("R fail %s" % String(ev.get("error", "")))
		quit()
		return
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.speed_scale = 0.0
	ap.play("cuts")

	var head: MeshInstance3D = null
	var t_used := -1.0
	for t in [1.0, 3.0, 6.0, 10.0]:
		ap.seek(t, true)
		await process_frame
		var h := _head_of(rn, "pl0000")
		if h != null and h.is_visible_in_tree():
			head = h
			t_used = t
			break
	if head == null:
		print("R no visible head under pl0000")
		quit()
		return
	print("P seek t=%.1f em1000=%s pl0000=%s" % [t_used,
			_head_pos(rn, "em1000"), _head_pos(rn, "pl0000")])

	var box: AABB = head.get_aabb()
	var c: Vector3 = head.global_transform * box.get_center()
	# the face looks along -Z of the head's own basis, so the camera goes that way and turns back
	var fwd: Vector3 = -head.global_transform.basis.z.normalized()
	var sz: Vector3 = box.size * head.global_transform.basis.get_scale()
	print("R head at %.3f,%.3f,%.3f size=%.3f,%.3f,%.3f fwd=%.2f,%.2f,%.2f" % [c.x, c.y, c.z,
			sz.x, sz.y, sz.z, fwd.x, fwd.y, fwd.z])
	var cam := Camera3D.new()
	cam.fov = 22.0
	world.add_child(cam)
	var aim: Vector3 = c + Vector3(0.0, sz.y * 0.18, 0.0)
	cam.global_position = aim + fwd * maxf(sz.y, sz.z) * 2.2
	cam.look_at(aim, Vector3.UP)
	await _shot(cam, "a_now")

	var n_changed := 0
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if String(mi.name) != "hair" or not _under(mi, "pl0000"):
			continue
		for si in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(si)
			if m == null:
				m = mi.mesh.surface_get_material(si)
			if not (m is BaseMaterial3D):
				continue
			var bm := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
			bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
			mi.set_surface_override_material(si, bm)
			n_changed += 1
	print("R hair blended surfaces=%d" % n_changed)
	await _shot(cam, "b_blend")
	print("R done")
	quit()


func _under(n: Node, who: String) -> bool:
	var p: Node = n
	while p != null:
		if String(p.name) == who:
			return true
		p = p.get_parent()
	return false


func _head_of(rn: Node, who: String) -> MeshInstance3D:
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if String(mi.name) == "head" and _under(mi, who):
			return mi
	return null


func _head_pos(rn: Node, who: String) -> String:
	var h := _head_of(rn, who)
	if h == null:
		return "none"
	var g: Vector3 = h.global_position
	return "(%.2f,%.2f,%.2f)" % [g.x, g.y, g.z]


func _shot(cam: Camera3D, tag: String) -> void:
	cam.current = true
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var p := "%s/%s.png" % [OUT, tag]
	var err := img.save_png(p)
	print("R shot %s err=%d" % [tag, err])
