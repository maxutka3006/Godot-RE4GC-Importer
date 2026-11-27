extends SceneTree
## Which mesh is actually drawn as Leon's head in r100s03: the archive entry, or a part the event's
## SetParts packet names, and what texture each of them carries.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/who"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": true})
	print("W ok=%s err=%s" % [str(res.get("ok", false)), String(res.get("error", ""))])
	var rn: Node3D = res.get("root")
	if rn == null:
		quit()
		return
	for c in rn.get_children():
		var nm := String(c.name)
		if not nm.begins_with("pl0000"):
			continue
		print("W body %s children=%d" % [nm, c.get_child_count()])
		for n in c.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			var v := 0
			var surf := mi.mesh.get_surface_count()
			if surf > 0:
				var arr := mi.mesh.surface_get_arrays(0)
				if arr.size() > 0 and arr[Mesh.ARRAY_VERTEX] != null:
					v = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			var tex := ""
			var m = mi.get_surface_override_material(0)
			if m == null and surf > 0:
				m = mi.mesh.surface_get_material(0)
			if m is BaseMaterial3D and (m as BaseMaterial3D).albedo_texture != null:
				var t: Texture2D = (m as BaseMaterial3D).albedo_texture
				tex = "%dx%d" % [t.get_width(), t.get_height()]
				if String(mi.name) in ["head", "ev0001", "face", "ev0002"]:
					var im: Image = t.get_image()
					if im != null:
						if im.is_compressed():
							im.decompress()
						im.save_png("%s/%s.png" % [OUT, String(mi.name)])
			print("W   %-12s vis=%s surf=%d verts=%d tex=%s" % [String(mi.name),
					str(mi.visible), surf, v, tex])
	quit()
