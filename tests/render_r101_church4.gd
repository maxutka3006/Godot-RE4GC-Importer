extends SceneTree
## r101 with the textured SAT ground, framed on the bell tower: the aim sits near the top of the
## spire so the whole tower fits, and the camera keeps 22–30 m of distance.
## Alpha-blended meshes are hidden — these are the shadow cards the importer draws opaque.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"
const OUT := "/home/user/workspace/frames/r101church4/"

var _win: Window


func _initialize() -> void:
	await _run()
	quit()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {
		"textures": true, "empty_grey": true, "etc_models": true,
		"sat_ground": true, "sat_ground_tile": 8, "emi_markers": false})
	if not bool(res["ok"]):
		print("R fail ", str(res["error"]))
		return
	var stats: Dictionary = res["stats"]
	print("R tris=%d ground=%d" % [int(stats["triangles"]), int(stats.get("sat_ground_polys", 0))])
	var root: Node3D = res["root"]
	_hide_blend(root)
	_win = get_root()
	var world := World3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.30, 0.60, 0.32)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.58, 0.56)
	env.ambient_light_energy = 0.9
	world.environment = env
	_win.world_3d = world
	var holder := Node3D.new()
	_win.add_child(holder)
	holder.add_child(root)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.2
	sun.rotation_degrees = Vector3(-48.0, -130.0, 0.0)
	holder.add_child(sun)
	var acc: Array = []
	_collect(root, acc)
	var best: Array = [0.0, Vector3.ZERO]
	for it in acc:
		if float(it[0]) > float(best[0]):
			best = it
	var t: Vector3 = best[1]
	print("R tower top=%.2f at (%.2f, %.2f)" % [float(best[0]), t.x, t.z])
	var shots: Array = [
		["g1", Vector3(t.x + 3.0, 11.0, t.z + 26.0), Vector3(t.x, 10.5, t.z)],
		["g2", Vector3(t.x - 15.0, 13.0, t.z + 22.0), Vector3(t.x, 10.0, t.z)],
		["g3", Vector3(t.x + 18.0, 14.0, t.z - 16.0), Vector3(t.x, 9.0, t.z)],
		["g4", Vector3(t.x - 28.0, 24.0, t.z + 28.0), Vector3(t.x, 8.0, t.z)],
	]
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.near = 0.1
	cam.far = 400.0
	holder.add_child(cam)
	cam.current = true
	for s in shots:
		cam.position = s[1]
		cam.look_at(s[2], Vector3.UP)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := _win.get_texture().get_image()
		img.save_png(OUT + str(s[0]) + ".png")
		print("R shot %s" % str(s[0]))
	print("R done")


func _hide_blend(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			var m := mi.mesh.surface_get_material(0) as StandardMaterial3D
			if m != null and m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
				mi.visible = false
		_hide_blend(c)


func _collect(n: Node, acc: Array) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).visible:
			var mi := c as MeshInstance3D
			var a: AABB = mi.global_transform * mi.get_aabb()
			acc.append([a.end.y, a.get_center()])
		_collect(c, acc)
