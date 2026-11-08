extends SceneTree
## The room is all there (109 867 triangles, sane edge lengths) yet the shots read as black
## spaghetti. This shoots the same frames with the albedo textures switched off: a solid readable
## level then means the meshes and the placement are right and the decoded textures are what is
## black, a still broken shape means something else.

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
	print("SHOT ", name)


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


func _frame(acc: Array, dir: Vector3) -> void:
	var c: Vector3 = (acc[0] + acc[1]) * 0.5
	var size: Vector3 = acc[1] - acc[0]
	var r: float = size.length() * 0.5
	var d: float = r / sin(deg_to_rad(cam.fov * 0.5)) * 1.02
	var dn: Vector3 = dir.normalized()
	var up: Vector3 = Vector3.UP if absf(dn.y) < 0.98 else Vector3.FORWARD
	cam.look_at_from_position(c + dn * d, c, up)
	cam.far = maxf(4000.0, d * 4.0)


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

	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": false})
	var holder := Node3D.new()
	holder.name = "Room"
	var room: Node3D = res["root"]
	room.rotation_degrees.y = -90.0
	holder.add_child(room)
	world.add_child(holder)
	var s: Dictionary = res["stats"]
	var acc := [Vector3(1e9, 1e9, 1e9), Vector3(-1e9, -1e9, -1e9)]
	_merge(holder, acc)
	print("BOX room placed=%d tris=%d size=%s" % [s.placed, s.triangles, str(acc[1] - acc[0])])

	var views := {"top": Vector3(0, 1, 0.001), "three": Vector3(-1, 0.8, -1)}
	for vn in views:
		_frame(acc, views[vn])
		await _shot("notex_" + String(vn))
	print("DONE")
	quit()
