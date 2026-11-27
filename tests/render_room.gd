extends SceneTree
## Renders the imported room from outside: a sky, a sun, and a camera parked far enough away to
## show the whole level. The room is turned -90 degrees about Y for the reference shots, because
## the game runs X-forward while the glTF reference is Z-forward, and the two only line up then.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const RL = preload("res://re4/Re4Light.gd")

const DAS := "res://../re4data/St1/r100.das"
const OUT := "res://../frames/"


func _shot(_cam: Camera3D, name: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("SHOT ", name)


func _merge(node: Node, acc: Array, pxf: Transform3D = Transform3D.IDENTITY) -> void:
	var xf: Transform3D = pxf
	if node is Node3D:
		xf = pxf * (node as Node3D).transform
	if node is MeshInstance3D and node.mesh != null:
		var mi: MeshInstance3D = node
		var aabb: AABB = mi.get_aabb()
		for cx in [aabb.position.x, aabb.end.x]:
			for cy in [aabb.position.y, aabb.end.y]:
				for cz in [aabb.position.z, aabb.end.z]:
					var w: Vector3 = xf * Vector3(cx, cy, cz)
					acc[0] = Vector3(minf(acc[0].x, w.x), minf(acc[0].y, w.y), minf(acc[0].z, w.z))
					acc[1] = Vector3(maxf(acc[1].x, w.x), maxf(acc[1].y, w.y), maxf(acc[1].z, w.z))
	for c in node.get_children():
		_merge(c, acc, xf)


func _initialize() -> void:
	var world := Node3D.new()
	world.name = "World"
	root.add_child(world)
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	var room: Node3D = res["root"]
	world.add_child(room)
	RL.add(world)

	var s: Dictionary = res["stats"]
	print("ROOM records %d placed %d meshes %d tris %d tpls %d tex_max %d untextured %d errors %d" % [
			s.records, s.placed, s.meshes, s.triangles, s.tpls, s.tex_max,
			s.untextured, (s.errors as Array).size()])

	var acc := [Vector3(1e9, 1e9, 1e9), Vector3(-1e9, -1e9, -1e9)]
	_merge(room, acc)
	print("ROOM_BOX lo=%s hi=%s size=%s center=%s" % [acc[0], acc[1], acc[1] - acc[0], (acc[0] + acc[1]) * 0.5])
	var c: Vector3 = (acc[0] + acc[1]) * 0.5
	var sz: Vector3 = acc[1] - acc[0]

	var cam := Camera3D.new()
	cam.far = 6000.0
	world.add_child(cam)
	cam.current = true

	# the level as the game lays it out, seen along its own axes
	cam.fov = 60.0
	cam.position = c + Vector3(0.001, sz.y * 2.2, 0.001)
	cam.look_at(c, Vector3(0, 0, -1))
	await _shot(cam, "room_top")

	cam.position = c + Vector3(-sz.x * 0.9, sz.y * 1.2, -sz.z * 1.4)
	cam.look_at(c, Vector3.UP)
	await _shot(cam, "room_far")

	# turned into the glTF axes so the reference can be laid next to it
	room.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	var rc: Vector3 = Vector3(c.z, c.y, -c.x)
	var rz: Vector3 = Vector3(sz.z, sz.y, sz.x)
	cam.position = rc + Vector3(-rz.x * 0.9, rz.y * 1.2, -rz.z * 1.4)
	cam.look_at(rc, Vector3.UP)
	await _shot(cam, "room_far_glb")

	cam.position = rc + Vector3(0.001, rz.y * 2.2, 0.001)
	cam.look_at(rc, Vector3(0, 0, -1))
	await _shot(cam, "room_top_glb")

	quit()
