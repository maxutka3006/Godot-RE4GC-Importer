extends SceneTree
## The 13 copies of the 35.8 x 4.4 x 17.0 mesh do not draw under CULL_BACK. MeshBuilder swaps the
## last two corners of every triangle because GX front faces are CCW while Godot's are CW; that
## assumes the source triangles agree with the vertex normals. Compare the emitted winding with the
## vertex normals: agree ~= total means a normal mesh, agree ~= 0 means it is wound the other way.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	_run()


func _run() -> void:
	print("L start")
	var st: Dictionary = SL.load_stage(PATH)
	print("L loaded")
	var res: Dictionary = RS.build(st, {"block": 1, "textures": false})
	print("L built ok=%s" % str(res.get("ok", false)))
	var root: Node3D = res.root
	var big := 0
	var ctrl := 0
	for mi in _meshes(root):
		var m: Mesh = mi.mesh
		if m == null or m.get_surface_count() == 0:
			continue
		var sz := m.get_aabb().size
		var is_big: bool = absf(sz.x - 35.8) < 1.0 and absf(sz.z - 17.0) < 1.5
		if not is_big and ctrl >= 4:
			continue
		var a: Array = m.surface_get_arrays(0)
		if a.size() <= Mesh.ARRAY_NORMAL or a[Mesh.ARRAY_VERTEX] == null or a[Mesh.ARRAY_NORMAL] == null:
			continue
		if a[Mesh.ARRAY_INDEX] == null:
			continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		@warning_ignore("integer_division")
		var tris := int(idx.size() / 3)
		if tris <= 0:
			continue
		var step := int(ceil(tris / 400.0))
		var agree := 0
		var total := 0
		var t := 0
		while t < tris:
			var i0 := idx[t * 3]
			var i1 := idx[t * 3 + 1]
			var i2 := idx[t * 3 + 2]
			var gn := (v[i1] - v[i0]).cross(v[i2] - v[i0])
			if gn.length() > 0.000001:
				gn = gn.normalized()
				var vn := n[i0] + n[i1] + n[i2]
				if vn.length() > 0.000001:
					if gn.dot(vn.normalized()) > 0.0:
						agree += 1
					total += 1
			t += step
		var mat := m.surface_get_material(0) as StandardMaterial3D
		var cm := -1
		if mat != null:
			cm = int(mat.cull_mode)
		print("W big=%s size=%s agree=%d/%d cull=%d name=%s" % [
			str(is_big), str(sz), agree, total, cm, str(mi.name)])
		if is_big:
			big += 1
		else:
			ctrl += 1
	print("W big=%d ctrl=%d" % [big, ctrl])
	print("W done")


func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out
