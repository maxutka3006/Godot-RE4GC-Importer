extends SceneTree
## Block01 of r100 alone: are the 13 copies of the 35.8 x 4.4 x 17.0 mesh a road chain or a heap?
## Second run: the first one hid the other meshes with `visible`, and the isolated frame came out empty;
## now the extra nodes are freed and the pairwise world-AABB overlap is printed as well, so the answer
## does not depend on the render alone.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/r100b01/"
const W := 1152
const H := 648

var vp: SubViewport
var cam: Camera3D


func _initialize() -> void:
	await _run()


func _setup() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.13, 0.45, 0.18)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.78, 0.80, 0.74)
	e.ambient_light_energy = 1.0
	we.environment = e
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 1.15
	vp.add_child(sun)
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.1
	cam.far = 4000.0
	vp.add_child(cam)


func _shot(name: String, eye: Vector3, target: Vector3) -> void:
	cam.global_position = eye
	cam.look_at(target, Vector3.UP)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("R shot %s" % name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"block": 1, "textures": true})
	var stats: Dictionary = res.get("stats", {})
	print("B ok=%s tris=%s placed=%s err=%d" % [str(res.get("ok", false)), str(stats.get("triangles", 0)), str(stats.get("placed", 0)), (stats.get("errors", []) as Array).size()])
	var root: Node3D = res.root
	_setup()
	vp.add_child(root)
	await process_frame
	await process_frame
	var mesh_nodes: Array = root.find_children("*", "MeshInstance3D", true, false)
	var big: Array = []
	var boxes: Array = []
	var box := AABB(Vector3(1e9, 1e9, 1e9), Vector3.ZERO)
	var first := true
	for mi in mesh_nodes:
		var m: Mesh = mi.mesh
		if m == null:
			continue
		var b: AABB = mi.global_transform * m.get_aabb()
		if first:
			box = b
			first = false
		else:
			box = box.merge(b)
		var sz: Vector3 = m.get_aabb().size
		if absf(sz.x - 35.8) < 0.8 and absf(sz.z - 17.0) < 0.8:
			big.append(mi)
			boxes.append(b)
	print("B nodes=%d big=%d box=%s" % [mesh_nodes.size(), big.size(), str(box)])
	# pairwise overlap: two copies of a 35.8 m piece that share more than half their footprint
	# cannot be laid end to end, whatever the render shows.
	var heavy := 0
	var pairs := 0
	for i in boxes.size():
		for j in range(i + 1, boxes.size()):
			var inter: AABB = (boxes[i] as AABB).intersection(boxes[j])
			pairs += 1
			if (inter.size.x * inter.size.z) > 0.5 * ((boxes[i] as AABB).size.x * (boxes[i] as AABB).size.z):
				heavy += 1
	print("O pairs=%d overlap_half_plus=%d" % [pairs, heavy])
	var c: Vector3 = box.get_center()
	var far: float = maxf(box.size.x, box.size.z) * 0.75 + 40.0
	await _shot("b1_all_top", c + Vector3(0.01, far, 0.01), c)
	await _shot("b1_all_iso", c + Vector3(far * 0.7, far * 0.55, far * 0.7), c)
	# Force a flat red material on the 13: if pixels appear, the geometry is there and only the
	# imported material was invisible (transparent or empty palette); if the frame stays empty,
	# there is nothing to draw at all.
	for mi in big:
		var mm: Mesh = mi.mesh
		var red := StandardMaterial3D.new()
		red.albedo_color = Color(0.9, 0.15, 0.1)
		red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		red.cull_mode = BaseMaterial3D.CULL_DISABLED
		var orig: Material = null
		if mm.get_surface_count() > 0:
			orig = mm.surface_get_material(0)
		mi.material_override = red
		var t := -1
		if orig is StandardMaterial3D:
			var sm := orig as StandardMaterial3D
			t = int(sm.transparency)
			print("B mat trans=%d alpha=%.2f tex=%s" % [t, sm.albedo_color.a, str(sm.albedo_texture != null)])
		else:
			print("B mat none-or-other=%s" % str(orig))
		print("B surf=%d verts=%d" % [mm.get_surface_count(), (mm.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if mm.get_surface_count() > 0 else 0])
	for mi in mesh_nodes:
		if not big.has(mi):
			mi.queue_free()
	await process_frame
	await process_frame
	var left: Array = root.find_children("*", "MeshInstance3D", true, false)
	print("B kept=%d" % left.size())
	await _shot("b2_big_top", c + Vector3(0.01, far, 0.01), c)
	await _shot("b2_big_iso", c + Vector3(far * 0.7, far * 0.55, far * 0.7), c)
	print("R done")
	quit()
