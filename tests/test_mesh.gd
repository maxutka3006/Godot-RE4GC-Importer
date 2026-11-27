extends SceneTree

const MB := preload("res://re4/MeshBuilder.gd")
const Tpl := preload("res://re4/TplTexture.gd")
const Parser := preload("res://re4/RE4BinaryParser.gd")

func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var c: Dictionary = Parser.open_container("/home/user/workspace/re4data/em/pl00.drs")
	print("container: ", c.ok, " records ", c.get("entries", []).size())
	var bin: PackedByteArray = PackedByteArray()
	var tpl: PackedByteArray = PackedByteArray()
	for e in c.entries:
		if e.tag == "BIN" and bin.is_empty():
			bin = e.data
		if e.tag == "TPL" and tpl.is_empty():
			tpl = e.data
	print("BIN ", bin.size(), " bytes, TPL ", tpl.size(), " bytes")

	var m: Dictionary = MB.parse(bin)
	if not m.ok:
		print("mesh ERROR: ", m.error)
		quit(1)
		return
	print("parts ", m.parts.size(), " | vtx ", m.n_vtx, " | nrm ", m.n_nrm,
		" | clr ", m.clr.size(), " | tex ", m.tex.size() / 2, " | shift ", m.shift,
		" | s8 ", m.nrm_s8, " | triangles ", MB.triangle_count(m))
	print("weights ", m.weights.size(), " first: ", m.weights[0].ids, " num=", m.weights[0].num)
	print("vertex 0: ", MB.position(m, 0), " normal 0: ", MB.normal(m, 0))

	var am: ArrayMesh = MB.to_array_mesh(m)
	print("ArrayMesh: surfaces ", am.get_surface_count(), " | AABB ", am.get_aabb())
	var verts := 0
	var tris := 0
	for i in am.get_surface_count():
		var arr: Array = am.surface_get_arrays(i)
		verts += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		@warning_ignore("integer_division")
		tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	print("after welding: vertices ", verts, " triangles ", tris)

	var sk: ArrayMesh = MB.to_array_mesh(m, {"bones": true})
	var sa: Array = sk.surface_get_arrays(0)
	print("skinning: bone indices ", (sa[Mesh.ARRAY_BONES] as PackedInt32Array).size(),
		" weights ", (sa[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).size(),
		" first ", (sa[Mesh.ARRAY_BONES] as PackedInt32Array).slice(0, 8))

	var p: Dictionary = Tpl.parse(tpl)
	if not p.ok:
		print("TPL ERROR: ", p.error)
	else:
		print("textures in the palette: ", p.textures.size())
		for t in p.textures:
			var img: Image = Tpl.to_image(t)
			var hc := HashingContext.new()
			hc.start(HashingContext.HASH_MD5)
			hc.update(img.get_data())
			print("  ", t.index, ": ", t.fmt_name, " ", t.width, "x", t.height,
				" md5 ", hc.finish().hex_encode().substr(0, 12),
				" centre ", img.get_pixel(t.width / 2, t.height / 2))
	print("time: ", Time.get_ticks_msec() - t0, " ms")
	quit(0)
