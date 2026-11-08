extends SceneTree
## r101 on a flat green background, framed on the room itself: the merged box is taken without
## stray outliers (a plane far below the village), and every empty palette slot is reported with
## the mesh that draws it.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS := "/home/user/workspace/re4data/St1/r101.das"
const OUT := "/home/user/workspace/frames/r101green2/"

var world: Node3D
var cam: Camera3D
var box := AABB()
var has := false
var small := AABB()
var has_small := false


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
	var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": true})
	var room: Node3D = res.root
	world.add_child(room)
	var s: Dictionary = res.stats
	print("R tris=%d meshes=%d placed=%d untextured=%d empty=%d" % [
		int(s.get("triangles", 0)), int(s.get("meshes", 0)), int(s.get("placed", 0)),
		int(s.get("untextured", 0)), int(s.get("empty_tex", 0))])

	var rows: Array = []
	var below: Array = []
	_walk(room, rows, below)
	rows.sort_custom(func(a, b): return a["vol"] > b["vol"])
	print("R biggest:")
	for i in mini(8, rows.size()):
		var r: Dictionary = rows[i]
		print("R  %-28s tex=%s size=(%.1f,%.1f,%.1f) y=%.1f" % [r["name"], r["tex"],
			r["a"].size.x, r["a"].size.y, r["a"].size.z, r["a"].get_center().y])
	print("R below -5 m: ", below.size())
	for i in mini(6, below.size()):
		var r: Dictionary = below[i]
		print("R  low %-24s y=%.1f size=(%.1f,%.1f,%.1f)" % [r["name"], r["a"].position.y,
			r["a"].size.x, r["a"].size.y, r["a"].size.z])
	print("R box pos=%s size=%s" % [small.position, small.size])

	cam = Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.1
	cam.far = 600.0
	world.add_child(cam)
	cam.current = true

	await _shot("v1_iso", Vector3(1.0, 0.85, 1.0), 1.05, 3.0)
	await _shot("v2_back", Vector3(-1.0, 0.6, -0.9), 1.05, 3.0)
	await _shot("v3_street", Vector3(1.0, 0.14, 0.35), 0.55, 5.0)
	await _shot("v4_top", Vector3(0.02, 1.0, 0.02), 1.0, 0.0)
	print("R done")


func _walk(n: Node, rows: Array, below: Array) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var mi := c as MeshInstance3D
			var a: AABB = mi.global_transform * mi.mesh.get_aabb()
			var tex := "?"
			if mi.mesh.get_surface_count() > 0:
				var m: Material = mi.mesh.surface_get_material(0)
				if m is StandardMaterial3D:
					var tx: Texture2D = (m as StandardMaterial3D).albedo_texture
					tex = "%dx%d" % [tx.get_width(), tx.get_height()] if tx != null else "none"
			rows.append({"name": mi.name, "a": a, "tex": tex, "vol": a.size.x * a.size.y * a.size.z})
			if a.get_center().y < -5.0:
				below.append({"name": mi.name, "a": a})
			# outliers: a single plane spanning the whole map is not the village
			if a.size.x < 150.0 and a.size.z < 150.0 and absf(a.get_center().y) < 40.0:
				if has_small:
					small = small.merge(a)
				else:
					small = a
					has_small = true
		_walk(c, rows, below)


func _shot(name: String, dir: Vector3, k: float, lift: float) -> void:
	var c: Vector3 = small.get_center() + Vector3(0.0, lift, 0.0)
	var r: float = maxf(small.size.x, maxf(small.size.y, small.size.z))
	cam.global_position = c + dir.normalized() * (r * k + 4.0)
	cam.look_at(c, Vector3.UP)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("R saved ", name)
