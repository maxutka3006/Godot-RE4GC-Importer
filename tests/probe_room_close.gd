extends SceneTree
## The far shots frame the whole 276 m level, so every building is a few pixels wide. This walks
## the camera into the level at eye height and looks along the long axis, the way the game does,
## to see whether the geometry is a coherent room with a road and walls or shards.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const RL = preload("res://re4/Re4Light.gd")

const DAS := "res://../re4data/St1/r100.das"
const OUT := "res://../frames/"

var cam: Camera3D


func _shot(name: String) -> void:
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	var bg: Color = img.get_pixel(2, 2)
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			if not img.get_pixel(x, y).is_equal_approx(bg):
				n += 1
	print("SHOT %s cover=%d" % [name, n * 4])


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
	root.size = Vector2i(640, 360)
	var world := Node3D.new()
	world.name = "World"
	root.add_child(world)
	RL.add(world)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.current = true
	cam.near = 0.05
	cam.fov = 70.0
	cam.far = 2000.0

	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	var holder := Node3D.new()
	holder.name = "Room"
	var room: Node3D = res["root"]
	holder.add_child(room)
	world.add_child(holder)
	var acc := [Vector3(1e9, 1e9, 1e9), Vector3(-1e9, -1e9, -1e9)]
	_merge(holder, acc)
	var c: Vector3 = (acc[0] + acc[1]) * 0.5
	var sz: Vector3 = acc[1] - acc[0]
	print("BOX lo=%s hi=%s center=%s size=%s" % [acc[0], acc[1], c, sz])

	# eye height, standing at one end of the long axis and looking at the other end
	var ends := [
		{"n": "close_a", "p": Vector3(acc[0].x + 8.0, c.y + 1.6, c.z), "t": Vector3(acc[1].x, c.y + 1.0, c.z + 4.0)},
		{"n": "close_b", "p": Vector3(c.x, c.y + 1.6, acc[0].z + 8.0), "t": Vector3(c.x + 4.0, c.y + 1.0, acc[1].z)},
		{"n": "close_c", "p": c + Vector3(-18.0, 6.0, 0.0), "t": c + Vector3(6.0, 0.0, 0.0)},
	]
	for e in ends:
		cam.look_at_from_position(e["p"], e["t"], Vector3.UP)
		await _shot(String(e["n"]))
	print("DONE")
	quit()
