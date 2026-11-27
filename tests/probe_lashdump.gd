extends SceneTree
## Dumps every albedo texture of Leon's model with its node and surface in the file name, so the
## lash card can be picked out by eye instead of guessed from a size.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/lash/"


func _initialize() -> void:
	await _run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": true})
	var rn: Node3D = res["root"]
	var keep: Node3D = null
	for c in rn.get_children():
		if String(c.name).begins_with("pl0000"):
			keep = c
	if keep == null:
		print("D no pl0000")
		quit()
		return
	var nodes := keep.find_children("*", "MeshInstance3D", true, false)
	print("D meshes=%d names=%s" % [nodes.size(), str(nodes.map(func(n): return String(n.name)))])
	var seen := {}
	var idx := 0
	for n in nodes:
		var mi := n as MeshInstance3D
		for si in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(si)
			if m == null:
				m = mi.mesh.surface_get_material(si)
			if not (m is BaseMaterial3D):
				continue
			var tx: Texture2D = (m as BaseMaterial3D).albedo_texture
			if tx == null or tx.get_image() == null:
				continue
			var img: Image = tx.get_image()
			if img.is_compressed():
				img.decompress()
			img = img.duplicate()
			img.convert(Image.FORMAT_RGBA8)
			var key := "%dx%d" % [img.get_width(), img.get_height()]
			# one file per distinct texture size+hash, but keep the first node/surface that used it
			var tag := "%s_s%d" % [String(mi.name), si]
			var p := "%s%02d_%s_%s.png" % [OUT, idx, tag, key]
			if not seen.has(key + str(mi.name)):
				img.save_png(p)
				seen[key + str(mi.name)] = true
				print("D %s %dx%d" % [p.get_file(), img.get_width(), img.get_height()])
				idx += 1
	print("D done files=%d" % idx)
	quit()
