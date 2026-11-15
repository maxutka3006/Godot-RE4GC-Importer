extends SceneTree
## Which works of r120 actually fill the frame on the 5th frame of cut 1, with the material state of
## each surface, so the slabs hiding the cabin can be named instead of guessed at.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const ROOM := "/home/user/workspace/re4data/St1/r120.das"
const CUT1_START := 19.0
const FPS := 29.97
const FRAME := 4


func _initialize() -> void:
	_go()


func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


func _mat(mi: MeshInstance3D, si: int) -> BaseMaterial3D:
	var m: Material = mi.get_surface_override_material(si)
	if m == null and mi.mesh != null and si < mi.mesh.get_surface_count():
		m = mi.mesh.surface_get_material(si)
	return m as BaseMaterial3D


func _surf_desc(mi: MeshInstance3D) -> String:
	var parts: Array = []
	for si in mini(mi.mesh.get_surface_count(), 3):
		var bm := _mat(mi, si)
		if bm == null:
			parts.append("null")
			continue
		var tex := "tex" if bm.albedo_texture != null else "NOTEX"
		parts.append("a=%.2f/%s/%s" % [bm.albedo_color.a, tex, _tr(bm.transparency)])
	return "/".join(parts)


func _tr(v: int) -> String:
	match v:
		0: return "opaque"
		1: return "alpha"
		2: return "scissor"
		3: return "hash"
	return str(v)


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)

	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "texrender": false, "sound": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)

	var st = SL.load_stage(ROOM)
	var rr = RS.build(st, {"build_meshes": true, "textures": true,
			"empty_grey": false, "script_models": true, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])

	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	cam.current = true
	var t: float = CUT1_START + float(FRAME) / FPS
	ap.speed_scale = 0.0
	ap.play("cuts")
	ap.seek(t, true)
	ap.speed_scale = 0.0
	await process_frame
	await process_frame

	print("K cam pos=", cam.global_position, " fov=", cam.fov)
	var view: Vector2 = root.get_visible_rect().size
	var centre := view * 0.5
	var meshes: Array = []
	_collect(rr["root"], meshes)

	var rows: Array = []
	for mi in meshes:
		if mi.mesh == null:
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		var mn := Vector2(INF, INF)
		var mx := Vector2(-INF, -INF)
		var skip := false
		for i in 8:
			var wp: Vector3 = box.get_endpoint(i)
			if cam.is_position_behind(wp):
				skip = true
				break
			var sp: Vector2 = cam.unproject_position(wp)
			mn = Vector2(minf(mn.x, sp.x), minf(mn.y, sp.y))
			mx = Vector2(maxf(mx.x, sp.x), maxf(mx.y, sp.y))
		if skip:
			continue
		var rect := Rect2(mn, mx - mn).intersection(Rect2(Vector2.ZERO, view))
		var cover: float = (rect.size.x * rect.size.y) / (view.x * view.y)
		if cover < 0.03:
			continue
		rows.append({"mi": mi, "cover": cover, "hit": rect.has_point(centre),
				"dist": cam.global_position.distance_to(box.get_center()), "box": box})

	rows.sort_custom(func(a, b): return float(a["cover"]) > float(b["cover"]))
	print("K in-frame works=", rows.size(), " meshes=", meshes.size())
	for i in mini(rows.size(), 18):
		var r: Dictionary = rows[i]
		var mi: MeshInstance3D = r["mi"]
		var b: AABB = r["box"]
		print("K w %-22s cover=%.2f centre=%s dist=%.1f size=(%.1f,%.1f,%.1f) %s" % [
				mi.name, float(r["cover"]), str(r["hit"]), float(r["dist"]),
				b.size.x, b.size.y, b.size.z, _surf_desc(mi)])
	for i in mini(rows.size(), 8):
		var r2: Dictionary = rows[i]
		var mi2: MeshInstance3D = r2["mi"]
		var bm2 := _mat(mi2, 0)
		if bm2 == null or bm2.albedo_texture == null:
			print("K A %-8s no tex" % mi2.name)
			continue
		var img: Image = bm2.albedo_texture.get_image()
		if img == null:
			print("K A %-8s no image" % mi2.name)
			continue
		if img.is_compressed():
			img.decompress()
		var w: int = img.get_width()
		var h: int = img.get_height()
		var lo := 1.0
		var hi := 0.0
		var cut := 0
		var n := 0
		for y in range(0, h, 4):
			for x in range(0, w, 4):
				var a: float = img.get_pixel(x, y).a
				lo = minf(lo, a)
				hi = maxf(hi, a)
				if a < 0.5:
					cut += 1
				n += 1
		print("K A %-8s %s %dx%d fmt=%d alpha min=%.2f max=%.2f below=%.0f%%" % [
				mi2.name, str(bm2.albedo_texture.resource_path).get_file(), w, h,
				img.get_format(), lo, hi, 100.0 * float(cut) / float(maxi(n, 1))])
	print("K done")
	quit()
