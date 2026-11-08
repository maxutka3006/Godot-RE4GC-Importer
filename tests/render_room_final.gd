extends SceneTree
## Final look at r100 with the empty-palette rule in place: one shot from far above (the whole
## 276 m strip) and two at eye height, then the same top shot with the rule off, so the difference
## the neutral swatch makes is visible side by side.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const RL = preload("res://re4/Re4Light.gd")

const DAS := "res://../re4data/St1/r100.das"
const OUT := "res://../frames/"

var cam: Camera3D


func _shot(nm: String) -> void:
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + nm + ".png")
	var bg: Color = img.get_pixel(2, 2)
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			if not img.get_pixel(x, y).is_equal_approx(bg):
				n += 1
	print("SHOT %s cover=%d" % [nm, n * 4])


func _merge(node: Node, acc: Array, pxf: Transform3D = Transform3D.IDENTITY) -> void:
	var xf: Transform3D = pxf
	if node is Node3D:
		xf = pxf * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var aabb: AABB = (node as MeshInstance3D).get_aabb()
		for cx in [aabb.position.x, aabb.end.x]:
			for cy in [aabb.position.y, aabb.end.y]:
				for cz in [aabb.position.z, aabb.end.z]:
					var w: Vector3 = xf * Vector3(cx, cy, cz)
					acc[0] = Vector3(minf(acc[0].x, w.x), minf(acc[0].y, w.y), minf(acc[0].z, w.z))
					acc[1] = Vector3(maxf(acc[1].x, w.x), maxf(acc[1].y, w.y), maxf(acc[1].z, w.z))
	for c in node.get_children():
		_merge(c, acc, xf)


func _initialize() -> void:
	root.size = Vector2i(960, 540)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.current = true
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 60.0

	for grey in [true, false]:
		var st: Dictionary = SL.load_stage(DAS, {})
		var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": grey})
		var s: Dictionary = res["stats"]
		var holder: Node3D = res["root"]
		world.add_child(holder)
		var acc := [Vector3(1e9, 1e9, 1e9), Vector3(-1e9, -1e9, -1e9)]
		_merge(holder, acc)
		var c: Vector3 = (acc[0] + acc[1]) * 0.5
		var sz: Vector3 = acc[1] - acc[0]
		print("BOX grey=%s placed=%d empty_tex=%d size=(%.1f,%.1f,%.1f)" % [str(grey),
				int(s.get("placed", 0)), int(s.get("empty_tex", 0)), sz.x, sz.y, sz.z])
		var tag := "grey" if grey else "raw"
		cam.look_at_from_position(c + Vector3(0.0, sz.y * 1.8 + 40.0, 0.0), c, Vector3(0.0, 0.0, -1.0))
		await _shot("room_top_" + tag)
		if grey:
			cam.fov = 70.0
			cam.look_at_from_position(Vector3(acc[0].x + 8.0, c.y + 1.6, c.z),
					Vector3(acc[1].x, c.y + 1.0, c.z + 4.0), Vector3.UP)
			await _shot("room_in_a")
			cam.look_at_from_position(Vector3(c.x, c.y + 1.6, acc[0].z + 8.0),
					Vector3(c.x + 4.0, c.y + 1.0, acc[1].z), Vector3.UP)
			await _shot("room_in_b")
			cam.fov = 60.0
		holder.queue_free()
		await process_frame
	print("DONE")
	quit()
