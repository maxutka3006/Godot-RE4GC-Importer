extends SceneTree
## Leon's head from eight sides with whatever materials the importer gives it right now: the
## turntable shot that tells a faceted cap or a card lying across the face from a real strand.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/head8"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.15, 0.18, 0.16)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.9
	env.environment = e
	world.add_child(env)
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-35, 25, 0)
	dl.light_energy = 1.2
	world.add_child(dl)

	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": true})
	if not res.get("ok", false):
		print("R fail %s" % String(res.get("error", "")))
		quit()
		return
	var rn: Node3D = res.get("root", null)
	world.add_child(rn)
	await process_frame

	var head: Node3D = null
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		if String(n.name) == "head":
			head = n as Node3D
			break
	if head == null:
		print("R no head")
		quit()
		return
	var mi := head as MeshInstance3D
	var box: AABB = mi.global_transform * mi.get_aabb()
	var c: Vector3 = box.get_center() + Vector3(0.0, box.size.y * 0.10, 0.0)
	print("R head at %.3f,%.3f,%.3f size=%.3f,%.3f,%.3f" % [c.x, c.y, c.z, box.size.x, box.size.y, box.size.z])

	for n in rn.find_children("*", "MeshInstance3D", true, false):
		var hr := n as MeshInstance3D
		if String(hr.name) != "hair":
			continue
		for si in hr.mesh.get_surface_count():
			var b: Material = hr.get_surface_override_material(si)
			if b == null:
				b = hr.mesh.surface_get_material(si)
			if b is BaseMaterial3D:
				var bm := b as BaseMaterial3D
				print("R hair s%d mode=%d thr=%.3f cull=%d shade=%d" % [si, bm.transparency,
						bm.alpha_scissor_threshold, bm.cull_mode, bm.shading_mode])

	var cam := Camera3D.new()
	cam.fov = 26.0
	world.add_child(cam)
	var dist: float = maxf(box.size.y, box.size.x) * 2.2
	for i in 8:
		var ang: float = TAU * float(i) / 8.0
		cam.global_position = c + Vector3(sin(ang) * dist, dist * 0.16, cos(ang) * dist)
		cam.look_at(c, Vector3.UP)
		cam.current = true
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		var p := "%s/v%02d.png" % [OUT, i]
		var err := img.save_png(p)
		print("R shot v%02d err=%d dir=%.0f" % [i, err, rad_to_deg(ang)])
	print("R done")
	quit()
