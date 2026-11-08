extends SceneTree
## Which hair surfaces draw the thin strands over Leon's forehead? Paints every hair surface a
## unique unshaded colour, hides every other mesh, renders the 4th cut and reads the eye region.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/hairid/"


func _initialize() -> void:
	_go()


func _mk(i: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var c: int = i + 1
	m.albedo_color = Color((c & 0xF) / 15.0, ((c >> 4) & 0xF) / 15.0, 1.0, 1.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": false, "lights": true, "fog": false, "etc": false, "collision": false,
			"block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var hair: MeshInstance3D = null
	var stack: Array = [rn]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and String(n.name) == "hair":
			var mi := n as MeshInstance3D
			if mi.mesh != null and (hair == null or mi.mesh.get_surface_count() > hair.mesh.get_surface_count()):
				hair = mi
		for c in n.get_children():
			stack.append(c)
	if hair == null:
		print("I no hair")
		quit()
		return
	var mesh: Mesh = hair.mesh
	var sk: Skeleton3D = hair.get_node_or_null(hair.skeleton) as Skeleton3D
	print("I hair node=%s surfs=%d bones=%d" % [str(hair.get_path()), mesh.get_surface_count(), sk.get_bone_count() if sk else -1])
	stack = [world]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and n != hair:
			(n as MeshInstance3D).visible = false
		for c in n.get_children():
			stack.append(c)
	for i in mesh.get_surface_count():
		hair.set_surface_override_material(i, _mk(i))
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	ap.seek(8.0, true)
	for i in 28:
		await process_frame
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + "id.png")
	var cnt := {}
	for y in range(90, 230):
		for x in range(580, 800):
			var p: Color = img.get_pixel(x, y)
			if p.b < 0.95:
				continue
			var code: int = int(round(p.r * 15.0)) + int(round(p.g * 15.0)) * 16
			if code > 0:
				cnt[code] = int(cnt.get(code, 0)) + 1
	var keys: Array = cnt.keys()
	keys.sort_custom(func(a, b): return int(cnt[a]) > int(cnt[b]))
	for k in keys.slice(0, 12):
		var s: int = int(k) - 1
		var arr: Array = mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var mn := Vector3(1e9, 1e9, 1e9)
		var mx := Vector3(-1e9, -1e9, -1e9)
		for p in v:
			mn = mn.min(p)
			mx = mx.max(p)
		print("I surf=%d px=%d verts=%d box=(%.3f %.3f %.3f)" % [s, int(cnt[k]), v.size(), (mx - mn).x, (mx - mn).y, (mx - mn).z])
	print("I done")
	quit()
