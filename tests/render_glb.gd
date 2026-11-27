extends SceneTree
## Renders the Sketchfab glTF of the same level through the same renderer, so the imported .das and
## the reference can be compared in one image instead of by prose.
##
## glTF is Y-up, metres, +Z forward; the game rooms are X-forward, so the reference is turned by
## -90 degrees about Y before its box is compared with the room's.

const RL = preload("res://re4/Re4Light.gd")

const GLB := "res://../refglb/source/1.glb"
const OUT := "res://../frames/"


func _shot(_cam: Camera3D, name: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("SHOT ", name)


func _merge(node: Node, acc: Array, parent_xf: Transform3D = Transform3D.IDENTITY) -> void:
	var xf: Transform3D = parent_xf
	if node is Node3D:
		xf = parent_xf * (node as Node3D).transform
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
	root.add_child(world)
	RL.add(world)

	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(GLB, state)
	print("GLB load err=", err)
	if err != OK:
		quit(1)
		return
	var scene: Node = doc.generate_scene(state)
	world.add_child(scene)
	print("GLB nodes=", _count(scene))

	var acc := [Vector3(1e9, 1e9, 1e9), Vector3(-1e9, -1e9, -1e9)]
	_merge(scene, acc)
	print("GLB_BOX lo=%s hi=%s size=%s center=%s" % [acc[0], acc[1], acc[1] - acc[0], (acc[0] + acc[1]) * 0.5])

	var c: Vector3 = (acc[0] + acc[1]) * 0.5
	var sz: Vector3 = acc[1] - acc[0]
	var cam := Camera3D.new()
	cam.far = 6000.0
	world.add_child(cam)
	cam.current = true

	cam.fov = 60.0
	cam.position = c + Vector3(-sz.x * 0.9, sz.y * 1.1, -sz.z * 0.9)
	cam.look_at(c, Vector3.UP)
	await _shot(cam, "glb_far")

	cam.position = c + Vector3(0.0, sz.y * 0.9, sz.z * 1.1)
	cam.look_at(c, Vector3.UP)
	await _shot(cam, "glb_side")

	cam.position = c + Vector3(0.001, sz.y * 2.2, 0.001)
	cam.look_at(c, Vector3(0, 0, -1))
	await _shot(cam, "glb_top")

	quit()


func _count(n: Node) -> int:
	var k := 1
	for c in n.get_children():
		k += _count(c)
	return k
