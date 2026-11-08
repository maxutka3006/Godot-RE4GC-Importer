extends SceneTree
## Two jobs in one pass. First the diagnosis: the big slabs stay black even when their filler
## texture is replaced by a neutral swatch, so the same view is shot three ways - lit, ambient
## only, and with every surface forced unshaded white - to tell shading from albedo. Then the
## final views of r100 under the WorldEnvironment and DirectionalLight3D the scene always carries.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const RL = preload("res://re4/Re4Light.gd")

const DAS := "res://../re4data/St1/r100.das"
const OUT := "res://../frames/"

var cam: Camera3D
var sun: DirectionalLight3D


func _mean(img: Image) -> float:
	var acc := 0.0
	var n := 0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			var c := img.get_pixel(x, y)
			acc += 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
			n += 1
	return acc / float(maxi(1, n))


func _shot(nm: String) -> void:
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + nm + ".png")
	print("SHOT %-14s mean=%.4f" % [nm, _mean(img)])


func _walk(n: Node, out: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi: MeshInstance3D = n
		out.append(mi)
	for c in n.get_children():
		_walk(c, out)


func _white(on: bool, list: Array) -> void:
	var m: StandardMaterial3D = null
	if on:
		m = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.82, 0.82, 0.82)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for mi in list:
		(mi as MeshInstance3D).material_override = m


func _initialize() -> void:
	root.size = Vector2i(960, 540)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	for c in world.get_children():
		if c is DirectionalLight3D:
			sun = c
	print("MODES env=%s sun=%s" % [str(world.get_node_or_null("WorldEnvironment") != null),
			str(sun != null)])
	cam = Camera3D.new()
	world.add_child(cam)
	cam.current = true
	cam.near = 0.05
	cam.far = 4000.0
	cam.fov = 60.0

	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	var holder: Node3D = res["root"]
	world.add_child(holder)
	var list: Array = []
	_walk(holder, list)
	var best: MeshInstance3D = null
	var best_d := 0.0
	for mi in list:
		var d: float = (mi as MeshInstance3D).mesh.get_aabb().size.length()
		if d > best_d:
			best_d = d
			best = mi
	if best != null:
		var aabb: AABB = best.mesh.get_aabb()
		var cw: Vector3 = best.global_transform * aabb.get_center()
		print("BIG %s diag=%.1f at=(%.1f,%.1f,%.1f)" % [String(best.name), best_d, cw.x, cw.y, cw.z])
		cam.look_at_from_position(cw + Vector3(22.0, 9.0, 26.0), cw, Vector3.UP)
		await _shot("diag_lit")
		if sun != null:
			sun.visible = false
		await _shot("diag_ambient")
		if sun != null:
			sun.visible = true
		_white(true, list)
		await _shot("diag_white")
		_white(false, list)

	var acc := [Vector3(1e9, 1e9, 1e9), Vector3(-1e9, -1e9, -1e9)]
	for mi in list:
		var aabb2: AABB = (mi as MeshInstance3D).mesh.get_aabb()
		var xf: Transform3D = (mi as MeshInstance3D).global_transform
		for cx in [aabb2.position.x, aabb2.end.x]:
			for cy in [aabb2.position.y, aabb2.end.y]:
				for cz in [aabb2.position.z, aabb2.end.z]:
					var w: Vector3 = xf * Vector3(cx, cy, cz)
					acc[0] = Vector3(minf(acc[0].x, w.x), minf(acc[0].y, w.y), minf(acc[0].z, w.z))
					acc[1] = Vector3(maxf(acc[1].x, w.x), maxf(acc[1].y, w.y), maxf(acc[1].z, w.z))
	var c: Vector3 = (acc[0] + acc[1]) * 0.5
	var sz: Vector3 = acc[1] - acc[0]
	print("BOX size=(%.1f,%.1f,%.1f) centre=(%.1f,%.1f,%.1f)" % [sz.x, sz.y, sz.z, c.x, c.y, c.z])
	cam.fov = 55.0
	cam.look_at_from_position(c + Vector3(0.0, sz.y * 1.6 + 60.0, 0.0), c, Vector3(0.0, 0.0, -1.0))
	await _shot("room_top")
	cam.fov = 70.0
	cam.look_at_from_position(Vector3(acc[0].x + 8.0, c.y + 1.6, c.z),
			Vector3(acc[1].x, c.y + 1.0, c.z + 4.0), Vector3.UP)
	await _shot("room_in_a")
	cam.look_at_from_position(Vector3(c.x, c.y + 1.6, acc[0].z + 8.0),
			Vector3(c.x + 4.0, c.y + 1.0, acc[1].z), Vector3.UP)
	await _shot("room_in_b")
	print("DONE")
	quit()
