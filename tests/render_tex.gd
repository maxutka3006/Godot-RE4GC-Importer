extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"
const OUT = "/home/user/workspace/frames/"
var cam: Camera3D

func _initialize() -> void:
	_go()

func _add_env(world: Node3D) -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 1.6
	we.environment = e
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -125, 0)
	sun.light_energy = 1.4
	world.add_child(sun)

func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + nm + ".png")
	print("SHOT %s" % nm)

func _walk(n: Node, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append(n)
	for c in n.get_children():
		_walk(c, out)

func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	_add_env(world)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 65.0
	world.add_child(cam)
	cam.current = true
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true, "block": -1})
	var holder: Node3D = res["root"]
	world.add_child(holder)
	for i in 4:
		await process_frame
	var list: Array = []
	_walk(holder, list)
	var tall: Array = []
	for mi in list:
		var m: MeshInstance3D = mi
		var bb: AABB = m.global_transform * m.mesh.get_aabb()
		tall.append({"name": str(m.name), "bb": bb, "h": bb.size.y, "c": bb.get_center()})
	tall.sort_custom(func(a, b): return float(a["h"]) > float(b["h"]))
	for k in 8:
		var t: Dictionary = tall[k]
		var bb: AABB = t["bb"]
		print("TALL %d %s h=%.1f sz=(%.1f,%.1f,%.1f) c=(%.1f,%.1f,%.1f)" % [k, t["name"], t["h"],
			bb.size.x, bb.size.y, bb.size.z, t["c"].x, t["c"].y, t["c"].z])
	print("MESHES %d tris=%d" % [list.size(), int(res["stats"].triangles)])
	# wide top view
	cam.look_at_from_position(Vector3(-22.0, 110.0, 80.0), Vector3(-22.0, 0.0, -13.0), Vector3.UP)
	await _shot("tx_top")
	# low view along the road
	cam.look_at_from_position(Vector3(-110.0, 2.2, 6.0), Vector3(-40.0, 4.0, -6.0), Vector3.UP)
	await _shot("tx_road")
	# close-up on the tallest structure
	var h0: Dictionary = tall[0]
	var c0: Vector3 = h0["c"]
	var d := maxf(14.0, float(h0["bb"].size.length()) * 0.9)
	cam.look_at_from_position(c0 + Vector3(d * 0.75, float(h0["h"]) * 0.55, d * 0.75), c0, Vector3.UP)
	await _shot("tx_house")
	# second closest structure
	var h1: Dictionary = tall[1]
	var c1: Vector3 = h1["c"]
	cam.look_at_from_position(c1 + Vector3(-16.0, 6.0, 16.0), c1, Vector3.UP)
	await _shot("tx_house2")
	print("DONE")
	quit()
