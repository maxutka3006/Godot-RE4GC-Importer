extends SceneTree
## r101 on a flat green background: only the room, one sun and ambient. No sky, no fog, no LIT.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"
const OUT := "/home/user/workspace/frames/r101green/"

var world: Node3D
var cam: Camera3D
var box := AABB()
var has := false


func _initialize() -> void:
	await _go()
	quit()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	world = Node3D.new()
	root.add_child(world)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.55, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 1.0, 1.0)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	world.add_child(sun)

	var st: Dictionary = SL.load_stage(DAS)
	if not st.get("ok", false):
		print("R load fail ", st.get("error", ""))
		return
	print("R blocks=", (st.get("blocks", []) as Array).size())
	var t0 := Time.get_ticks_msec()
	var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": true})
	var ms := Time.get_ticks_msec() - t0
	var room: Node3D = res.root
	world.add_child(room)
	var s: Dictionary = res.stats
	print("R ms=%d tris=%d meshes=%d placed=%d records=%d untextured=%d empty=%d errors=%d" % [
		ms, int(s.get("triangles", 0)), int(s.get("meshes", 0)), int(s.get("placed", 0)),
		int(s.get("records", 0)), int(s.get("untextured", 0)), int(s.get("empty_tex", 0)),
		(s.get("errors", []) as Array).size()])

	_collect(room)
	print("R box pos=%s size=%s" % [box.position, box.size])

	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.1
	cam.far = 400.0
	world.add_child(cam)
	cam.current = true

	await _shot("v1_iso", Vector3(1.0, 1.15, 1.0), 1.15)
	await _shot("v2_back", Vector3(-1.0, 0.55, -1.0), 1.15)
	await _shot("v3_ground", Vector3(1.0, 0.10, 0.25), 0.75)
	await _shot("v4_top", Vector3(0.02, 1.0, 0.02), 1.05)
	print("R done")


func _collect(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var a: AABB = (c as MeshInstance3D).global_transform * (c as MeshInstance3D).mesh.get_aabb()
			if has:
				box = box.merge(a)
			else:
				box = a
				has = true
		_collect(c)


func _shot(name: String, dir: Vector3, k: float) -> void:
	var c: Vector3 = box.get_center()
	var r: float = maxf(box.size.x, maxf(box.size.y, box.size.z))
	cam.global_position = c + dir.normalized() * (r * k + 6.0)
	cam.look_at(c, Vector3.UP)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("R saved ", name, " cam=", cam.global_position)
