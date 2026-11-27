extends SceneTree
## What material actually sits on the surfaces that own the black pixels? The id buffer named
## Block01/w059, w022, w013 and w030, so this prints every surface of every node with those names,
## through the override first and the mesh material second.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const WANT := ["w059", "w022", "w013", "w030"]


func _initialize() -> void:
	_go()


func _mean(tex: Texture2D) -> float:
	if tex == null:
		return -1.0
	var img: Image = tex.get_image()
	if img == null:
		return -2.0
	if img.is_compressed():
		img = img.duplicate()
		img.decompress()
	var s := 0.0
	var n := 0
	@warning_ignore("integer_division")
	for y in range(0, img.get_height(), maxi(1, img.get_height() / 8)):
		@warning_ignore("integer_division")
		for x in range(0, img.get_width(), maxi(1, img.get_width() / 8)):
			s += img.get_pixel(x, y).v
			n += 1
	return s / maxf(1.0, float(n))


func _go() -> void:
	var stage: Dictionary = SL.load_stage(ROOM, {})
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": false, "lights": true, "fog": false, "etc": false, "collision": false,
			"block": -1})
	if not rr.get("ok", false):
		print("Q fail %s" % str(rr.get("error", "")))
		quit()
		return
	var room: Node3D = rr["root"]
	var seen := 0
	for mi in room.find_children("*", "MeshInstance3D", true, false):
		var name_s := String(mi.name)
		if not (name_s in WANT):
			continue
		seen += 1
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		print("Q node=%s path=%s surfs=%d over=%s" % [name_s, str(room.get_path_to(mi)),
			mesh.get_surface_count() if mesh else -1, str((mi as MeshInstance3D).material_override != null)])
		if mesh == null:
			continue
		for si in mesh.get_surface_count():
			var mat: Material = (mi as MeshInstance3D).get_surface_override_material(si)
			if mat == null:
				mat = mesh.surface_get_material(si)
			if mat == null:
				print("Q   surf=%d mat=null" % si)
				continue
			if mat is StandardMaterial3D:
				var b: StandardMaterial3D = mat
				print("Q   surf=%d albedo=(%.2f,%.2f,%.2f,%.2f) tex=%s mean=%.3f cull=%d alpha=%d shade=%d" % [
					si, b.albedo_color.r, b.albedo_color.g, b.albedo_color.b, b.albedo_color.a,
					"%dx%d" % [b.albedo_texture.get_width(), b.albedo_texture.get_height()] if b.albedo_texture else "none",
					_mean(b.albedo_texture), b.cull_mode, b.transparency, b.shading_mode])
			else:
				print("Q   surf=%d mat=%s" % [si, mat.get_class()])
	print("Q nodes=%d" % seen)
	quit()
