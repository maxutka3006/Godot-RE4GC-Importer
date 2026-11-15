extends SceneTree
## Which surface of the car is actually drawn at the pixel the reader marked. Every surface is
## overridden with flat magenta in turn and the framebuffer is sampled at three points, so the answer
## comes from the render and not from a guess about materials.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const FPS := 29.97
const FRAME := 575
const FOV_SCALE := 0.752
const PTS := [Vector2i(870, 500), Vector2i(800, 470), Vector2i(930, 545)]


func _initialize() -> void:
	_go()


func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "sound": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	ap.speed_scale = 0.0
	ap.play("cuts")
	ap.seek(float(FRAME) / FPS, true)
	ap.speed_scale = 0.0
	await process_frame
	cam.fov = cam.fov * FOV_SCALE
	await RenderingServer.frame_post_draw
	var meshes: Array = []
	_collect(rn, meshes)
	print("P meshes=", meshes.size())
	var total := 0
	for mi in meshes:
		var nm := String(mi.get_parent().name) if mi.get_parent() != null else String(mi.name)
		if not nm.begins_with("obm"):
			continue
		var mc: Mesh = mi.mesh
		if mc == null:
			continue
		for si in mc.get_surface_count():
			total += 1
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(1, 0, 1)
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(si, m)
			await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			var nh := 0
			for p in PTS:
				var c: Color = img.get_pixel(p.x, p.y)
				if c.r > 0.5 and c.b > 0.5 and c.g < 0.3:
					nh += 1
			mi.set_surface_override_material(si, null)
			if nh > 0:
				var ts := "-"
				var mat = mc.surface_get_material(si)
				if mat is BaseMaterial3D:
					var t: Texture2D = (mat as BaseMaterial3D).albedo_texture
					if t != null:
						ts = "%dx%d" % [t.get_width(), t.get_height()]
				print("P hit %s s%d tex=%s pts=%d" % [nm, si, ts, nh])
	print("P surfaces=", total)
	quit()
