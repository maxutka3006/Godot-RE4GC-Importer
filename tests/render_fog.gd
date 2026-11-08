extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"
const OUT = "/home/user/workspace/frames/"
var cam: Camera3D

func _initialize() -> void:
	_go()

func _build(world: Node3D, fog: bool) -> Node3D:
	var st: Dictionary = SL.load_stage(DAS, {"lights": true})
	var res: Dictionary = RS.build(st, {"textures": true, "lights": true, "fog": fog})
	var holder: Node3D = res["root"]
	world.add_child(holder)
	for i in 2:
		await process_frame
	var f: Dictionary = (res["stats"] as Dictionary).get("fog", {})
	print("FOG mode=%s type=%d start=%.1f end=%.1f col=%s" % [str(fog), int(f.get("type", -1)),
			float(f.get("start", 0.0)), float(f.get("end", 0.0)), str(f.get("color", Color.BLACK))])
	return holder

func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 60.0
	world.add_child(cam)
	var holder: Node3D = await _build(world, false)
	var box: AABB = _aabb(holder)
	var c: Vector3 = box.get_center()
	cam.look_at_from_position(c + Vector3(-70.0, 4.0, -30.0), c + Vector3(0.0, 0.0, 0.0), Vector3.UP)
	await _shot("fog_off")
	var st2: Dictionary = SL.load_stage(DAS, {})
	var res2: Dictionary = RS.build(st2, {"textures": true, "fog": true})
	var holder2: Node3D = res2["root"]
	world.add_child(holder2)
	for i in 2:
		await process_frame
	print("FOG applied=%d start=%.1f end=%.1f col=%s" % [int((res2["stats"] as Dictionary).get("fog_applied", 0)),
			float((res2["stats"] as Dictionary).get("fog", {}).get("start", 0.0)),
			float((res2["stats"] as Dictionary).get("fog", {}).get("end", 0.0)),
			str((res2["stats"] as Dictionary).get("fog", {}).get("color", Color.BLACK))])
	holder.visible = false
	await _shot("fog_on")
	print("DONE")

func _aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	var stack: Array = [n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D and (cur as MeshInstance3D).mesh != null:
			var mi := cur as MeshInstance3D
			var b: AABB = mi.global_transform * mi.mesh.get_aabb()
			out = b if first else out.merge(b)
			first = false
		for ch in cur.get_children():
			stack.append(ch)
	return out

func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + nm + ".png")
	var bg: Color = img.get_pixel(2, 2)
	var n := 0
	var sum := 0.0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			var p: Color = img.get_pixel(x, y)
			if p != bg:
				n += 1
				sum += (p.r + p.g + p.b) / 3.0
	print("SHOT %s cover=%d mean=%.4f" % [nm, n, sum / float(maxi(n, 1))])
