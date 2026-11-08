extends SceneTree
## Which mesh carries the fringe and how its material is set up: alpha, cull, specular.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(640, 360)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	if not ev.get("ok", true):
		print("M build failed %s" % str(ev.get("error", "")))
		quit()
		return
	var sc: Node = ev["root"]
	root.add_child(sc)
	for i in 4:
		await process_frame
	var meshes: Array = sc.find_children("*", "MeshInstance3D", true, false)
	print("M meshes=%d" % meshes.size())
	for mi in meshes:
		var m: Mesh = mi.mesh
		if m == null:
			continue
		var hair := false
		var surfs := m.get_surface_count()
		for s in surfs:
			var arr: Array = m.surface_get_arrays(s)
			if arr.size() <= Mesh.ARRAY_BONES:
				continue
			var b = arr[Mesh.ARRAY_BONES]
			if b == null:
				continue
			for v in b:
				if int(v) >= 65 and int(v) <= 85:
					hair = true
					break
			if hair:
				break
		if not hair:
			continue
		print("M node=%s surfs=%d" % [mi.name, surfs])
		for s in surfs:
			var arr2: Array = m.surface_get_arrays(s)
			var bones_used := ""
			if arr2.size() > Mesh.ARRAY_BONES and arr2[Mesh.ARRAY_BONES] != null:
				var mn := 999
				var mx := -1
				for v in arr2[Mesh.ARRAY_BONES]:
					mn = mini(mn, int(v))
					mx = maxi(mx, int(v))
				bones_used = "%d..%d" % [mn, mx]
			var mat: Material = mi.get_surface_override_material(s)
			if mat == null:
				mat = m.surface_get_material(s)
			if mat == null:
				print("M   surf=%d bones=%s material=null" % [s, bones_used])
				continue
			var line := "M   surf=%d bones=%s mat=%s" % [s, bones_used, mat.get_class()]
			if mat is BaseMaterial3D:
				var bm: BaseMaterial3D = mat
				line += " tex=%s alpha=%d cull=%d spec=%d met=%.2f rough=%.2f shade=%d blend=%d" % [
					str(bm.albedo_texture.resource_path if bm.albedo_texture else "none"),
					bm.transparency, bm.cull_mode, bm.specular_mode,
					bm.metallic, bm.roughness, bm.shading_mode, bm.blend_mode]
				line += " alpha_scissor=%.2f vcol=%s" % [bm.alpha_scissor_threshold, str(bm.vertex_color_use_as_albedo)]
			elif mat is ShaderMaterial:
				var sm: ShaderMaterial = mat
				line += " shader=%s params=%s" % [
					str(sm.shader.resource_path if sm.shader else "none"),
					str(sm.shader_parameter_get_list())]
			print(line)
	quit()
