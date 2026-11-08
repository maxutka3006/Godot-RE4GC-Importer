extends SceneTree
## Pairs the imported .das room with the Sketchfab glTF of the same level: the same three camera
## angles, each framed automatically from its own bounding box. The room is shot first and the glTF
## second, so a slow load of the reference cannot cost the room its images.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const RL = preload("res://re4/Re4Light.gd")

const DAS := "res://../re4data/St1/r100.das"
const GLB := "res://../refglb/source/1.glb"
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
	var res: Dictionary = RS.build(st, {"textures": true})
	var holder := Node3D.new()
	holder.name = "Room"
	var room: Node3D = res["root"]
	room.rotation_degrees.y = -90.0
	holder.add_child(room)
	world.add_child(holder)
	var s: Dictionary = res["stats"]
	var acc := [Vector3(1e9, 1e9, 1e9), Vector3(-1e9, -1e9, -1e9)]
	_merge(holder, acc)
	print("BOX room placed=%d tris=%d untextured=%d tex_max=%d size=%s" % [
			s.placed, s.triangles, s.untextured, s.tex_max, str(acc[1] - acc[0])])

	var views := {"top": Vector3(0, 1, 0.001), "three": Vector3(-1, 0.8, -1),
			"side": Vector3(0, 0.12, -1)}
	for vn in views:
		_frame(acc, views[vn])
		await _shot("cmp_room_" + String(vn))

	holder.visible = false
	# a .glb is not a resource the runtime can load(): GLTFDocument parses it straight from disk
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err: int = doc.append_from_file(GLB, state)
	print("BOX glb parse=", err)
	if err != OK:
		print("FAIL glb")
		quit()
		return
	var ref := Node3D.new()
	ref.name = "Ref"
	ref.add_child(doc.generate_scene(state))
	world.add_child(ref)
	var acc2 := [Vector3(1e9, 1e9, 1e9), Vector3(-1e9, -1e9, -1e9)]
	_merge(ref, acc2)
	print("BOX glb size=%s center=%s" % [acc2[1] - acc2[0], (acc2[0] + acc2[1]) * 0.5])
	for vn in views:
		_frame(acc2, views[vn])
		await _shot("cmp_ref_" + String(vn))
	print("DONE")
	quit()
