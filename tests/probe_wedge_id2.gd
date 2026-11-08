extends SceneTree
## Which work draws the black band between the floor and the wall? Builds the room and the event
## apart (the room is StageLoader + Re4Stage, the event is EvdImporter), renders the frame, then
## paints every room mesh an unshaded colour that encodes its index and renders again. The second
## frame is an id buffer: at any pixel that came out black, its colour names the mesh that owns it.
const EI = preload("res://re4/EvdImporter.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/wedge2/"
const W := 1152
const H := 648


func _initialize() -> void:
	_go()


func _shot(path: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(W, H)
	var stage: Dictionary = SL.load_stage(ROOM, {})
	var rr: Dictionary = RS.build(stage, {"pal_debug": true, "build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": false, "lights": true, "fog": false, "etc": false, "collision": false,
			"block": -1})
	if not rr.get("ok", false):
		print("W room fail %s" % str(rr.get("error", "")))
		quit()
		return
	var room: Node3D = rr["root"]
	room.name = "Room"
	root.add_child(room)
	var ev: Dictionary = EI.new().build_event_scene(EVD, {"characters": false, "filters": false})
	var sc: Node = ev.get("root")
	if sc == null:
		print("W no event root")
		quit()
		return
	root.add_child(sc)
	for i in 12:
		await process_frame
	var ap: AnimationPlayer = ev.get("player")
	if ap == null:
		ap = sc.find_child("AnimationPlayer", true, false)
	if ap != null and ap.has_animation("cuts"):
		ap.play("cuts")
		ap.seek(0.0, true)
		ap.pause()
	for i in 6:
		await process_frame
	var cam: Camera3D = root.get_camera_3d()
	if cam == null:
		print("W nocam")
		quit()
		return
	cam.current = true
	print("W cam=%s fov=%.2f pos=%s" % [cam.name, cam.fov, str(cam.global_position)])
	var meshes: Array = room.find_children("*", "MeshInstance3D", true, false)
	print("W room_meshes=%d tris=%d" % [meshes.size(), int(rr.get("stats", {}).get("triangles", 0))])
	await _shot(OUT + "normal.png")
	var names := {}
	var i := 0
	for mi in meshes:
		var m3: MeshInstance3D = mi
		if m3.mesh == null or not m3.is_visible_in_tree():
			continue
		i += 1
		names[str(i)] = String(m3.get_path()).replace("/root/Room/", "")
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(float((i + 1) & 255) / 255.0, float(((i + 1) >> 8) & 255) / 255.0, 0.5)
		mat.vertex_color_use_as_albedo = false
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		for s in m3.mesh.get_surface_count():
			m3.set_surface_override_material(s, mat)
	await _shot(OUT + "ids.png")
	var f := FileAccess.open(OUT + "names.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(names))
	f.close()
	print("W painted=%d" % i)
	print("W done")
	quit()
