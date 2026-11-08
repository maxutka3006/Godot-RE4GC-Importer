extends SceneTree
## r101 with the textured SAT ground, framed on the bell tower from eye level. Shadow cards are
## hidden: the importer currently draws them opaque, so in a low shot they cover the whole square
## with a black blob.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"
const OUT := "/home/user/workspace/frames/r101church2/"

var _win: Window
var _hidden := 0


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
	_hide_shadows(root)
	print("R hidden shadow meshes=%d" % _hidden)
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
	holder.add_child(root)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.15
	sun.rotation_degrees = Vector3(-50.0, -135.0, 0.0)
	holder.add_child(sun)
	var acc: Array = []
	_collect(root, acc)
	var best: Array = [0.0, Vector3.ZERO]
	for it in acc:
		if float(it[0]) > float(best[0]):
			best = it
	var top: float = float(best[0])
	var tower: Vector3 = best[1]
	print("R tower top=%.2f at (%.2f, %.2f)" % [top, tower.x, tower.z])
	var aim := Vector3(tower.x, 6.5, tower.z)
	var shots: Array = [
		["e1_square", Vector3(tower.x + 1.0, 2.0, tower.z + 15.0), aim],
		["e2_side", Vector3(tower.x + 13.0, 2.2, tower.z + 9.0), aim],
		["e3_close", Vector3(tower.x - 4.0, 1.8, tower.z + 7.0), Vector3(tower.x, 5.0, tower.z)],
		["e4_high", Vector3(tower.x - 12.0, 14.0, tower.z + 16.0), Vector3(tower.x, 5.0, tower.z)],
	]
	var cam := Camera3D.new()
	cam.fov = 68.0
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


func _hide_shadows(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			var m := mi.mesh.surface_get_material(0) as StandardMaterial3D
			if m != null and String(m.resource_name).to_lower().contains("shadow"):
				mi.visible = false
				_hidden += 1
		_hide_shadows(c)


func _collect(n: Node, acc: Array) -> void:
	for c in n.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).visible:
			var mi := c as MeshInstance3D
			var a: AABB = mi.global_transform * mi.get_aabb()
			acc.append([a.end.y, a.get_center()])
		_collect(c, acc)
