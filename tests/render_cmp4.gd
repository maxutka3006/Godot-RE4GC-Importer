extends SceneTree
## Comparative pass: the .das room and the Sketchfab glTF under the same sky, sun and framing, plus
## a close shot of the record the Scroll Tool lists as NO 089 (block 1, index 89 - the 16 x 17 m
## patch the reader reads as ground).

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const RL = preload("res://re4/Re4Light.gd")

const DAS := "res://../re4data/St1/r100.das"
const GLB := "res://../refglb/model.glb"
const OUT := "res://../frames/"

var cam: Camera3D
var world: Node3D


func _walk(n: Node, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append(n)
	for c in n.get_children():
		_walk(c, out)


func _box(list: Array) -> Array:
	var lo := Vector3(1e9, 1e9, 1e9)
	var hi := Vector3(-1e9, -1e9, -1e9)
	for mi in list:
		var aabb: AABB = (mi as MeshInstance3D).mesh.get_aabb()
		var xf: Transform3D = (mi as MeshInstance3D).global_transform
		for cx in [aabb.position.x, aabb.end.x]:
			for cy in [aabb.position.y, aabb.end.y]:
				for cz in [aabb.position.z, aabb.end.z]:
					var w: Vector3 = xf * Vector3(cx, cy, cz)
					lo = Vector3(minf(lo.x, w.x), minf(lo.y, w.y), minf(lo.z, w.z))
					hi = Vector3(maxf(hi.x, w.x), maxf(hi.y, w.y), maxf(hi.z, w.z))
	return [lo, hi]


func _shot(nm: String) -> void:
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + nm + ".png")
	print("SHOT %s" % nm)


func _initialize() -> void:
	root.size = Vector2i(960, 540)
	world = Node3D.new()
	root.add_child(world)
	RL.add(world)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.current = true
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 60.0

	# --- our .das room ---------------------------------------------------------------------
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	var holder: Node3D = res["root"]
	world.add_child(holder)
	# global transforms exist only after the tree runs a frame; measuring straight after add_child
	# collapses the room onto the origin (it reads 54 m instead of 275 m)
	for i in 2:
		await process_frame
	var list: Array = []
	_walk(holder, list)
	var b: Array = _box(list)
	var lo: Vector3 = b[0]
	var hi: Vector3 = b[1]
	var c: Vector3 = (lo + hi) * 0.5
	var sz: Vector3 = hi - lo
	print("BOX ours meshes=%d size=(%.1f,%.1f,%.1f) centre=(%.1f,%.1f,%.1f)" % [
			list.size(), sz.x, sz.y, sz.z, c.x, c.y, c.z])
	cam.fov = 55.0
	cam.look_at_from_position(c + Vector3(0.0, sz.y * 1.6 + 60.0, 0.0), c, Vector3(0.0, 0.0, -1.0))
	await _shot("cmp4_ours_top")
	cam.fov = 70.0
	cam.look_at_from_position(Vector3(lo.x + 8.0, c.y + 1.6, c.z),
			Vector3(hi.x, c.y + 1.0, c.z + 4.0), Vector3.UP)
	await _shot("cmp4_ours_in")
	# the NO 089 patch: block 1, index 89, 16.1 x 3.4 x 17.5 m at (-99.3, -3.5, -10.8)
	var patch := Vector3(-99.3, -3.5, -10.8) + Vector3(8.0, 0.0, 8.7)
	cam.fov = 65.0
	cam.look_at_from_position(patch + Vector3(0.0, 22.0, 24.0), patch, Vector3.UP)
	await _shot("cmp4_ours_ground")
	holder.visible = false

	# --- the reference glTF -----------------------------------------------------------------
	var doc := GLTFDocument.new()
	var gstate := GLTFState.new()
	var err: int = doc.append_from_file(GLB, gstate)
	print("GLB load=%d" % err)
	if err == OK:
		var scene: Node = doc.generate_scene(gstate)
		world.add_child(scene)
		var rlist: Array = []
		_walk(scene, rlist)
		var rb: Array = _box(rlist)
		var rlo: Vector3 = rb[0]
		var rhi: Vector3 = rb[1]
		var rc: Vector3 = (rlo + rhi) * 0.5
		var rsz: Vector3 = rhi - rlo
		print("BOX glb meshes=%d size=(%.1f,%.1f,%.1f) centre=(%.1f,%.1f,%.1f)" % [
				rlist.size(), rsz.x, rsz.y, rsz.z, rc.x, rc.y, rc.z])
		cam.fov = 55.0
		cam.look_at_from_position(rc + Vector3(0.0, rsz.y * 1.6 + 60.0, 0.0), rc, Vector3(0.0, 0.0, -1.0))
		await _shot("cmp4_glb_top")
		cam.fov = 70.0
		cam.look_at_from_position(Vector3(rlo.x + 8.0, rc.y + 1.6, rc.z),
				Vector3(rhi.x, rc.y + 1.0, rc.z + 4.0), Vector3.UP)
		await _shot("cmp4_glb_in")
	print("DONE")
	quit()
