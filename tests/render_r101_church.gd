extends SceneTree
## r101 with the textured SAT ground, framed on the bell tower: the camera is placed around the
## tallest mesh of the room, so the church is in frame whatever its position turns out to be.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"
const OUT := "/home/user/workspace/frames/r101church/"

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
	print("R tris=%d placed=%d ground=%d" % [int(stats["triangles"]), int(stats["placed"]),
			int(stats.get("sat_ground_polys", 0))])
	_win = get_root()
	var world := World3D.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.30, 0.60, 0.32)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.56, 0.54)
	env.ambient_light_energy = 0.85
	world.environment = env
	_win.world_3d = world
	var holder := Node3D.new()
	_win.add_child(holder)
	holder.add_child(res["root"])
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.15
	sun.rotation_degrees = Vector3(-50.0, -135.0, 0.0)
	holder.add_child(sun)
	var acc: Array = []
	_collect(res["root"], acc)
	var best: Array = [0.0, Vector3.ZERO]
	for it in acc:
		if float(it[0]) > float(best[0]):
			best = it
	var top: float = float(best[0])
	var tower: Vector3 = best[1]
	print("R tower top=%.2f at (%.2f, %.2f)" % [top, tower.x, tower.z])
	var aim := Vector3(tower.x, minf(top * 0.5, 9.0), tower.z)
	var shots: Array = [
		["d1_n", Vector3(tower.x, 8.0, tower.z + 26.0), aim],
		["d2_e", Vector3(tower.x + 26.0, 8.0, tower.z), aim],
		["d3_s", Vector3(tower.x, 8.0, tower.z - 26.0), aim],
		["d4_w", Vector3(tower.x - 26.0, 8.0, tower.z), aim],
		["d5_eye", Vector3(tower.x - 9.0, 2.0, tower.z + 12.0), Vector3(tower.x, 5.0, tower.z)],
	]
	var cam := Camera3D.new()
	cam.fov = 65.0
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
		print("R shot %s cam=(%.1f, %.1f, %.1f)" % [str(s[0]), (s[1] as Vector3).x,
				(s[1] as Vector3).y, (s[1] as Vector3).z])
	print("R done")


func _collect(n: Node, acc: Array) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			var a: AABB = mi.global_transform * mi.get_aabb()
			acc.append([a.end.y, a.get_center()])
		_collect(c, acc)
