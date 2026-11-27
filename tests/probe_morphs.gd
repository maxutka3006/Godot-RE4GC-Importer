extends SceneTree
## Are Leon's eyes blend shapes? The model has no eye bones — only hair roots sit near the face —
## so the pupils are either separate textured parts or morph targets. Print every blend shape of
## Leon's skinned meshes and the count of surfaces, so the question is answered by data.
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _all(n: Node, out: Array = []) -> Array:
	out.append(n)
	for c in n.get_children():
		_all(c, out)
	return out


func _go() -> void:
	root.size = Vector2i(640, 360)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	if not ev.get("ok", true):
		print("M build failed %s" % str(ev.get("error", "")))
		quit()
		return
	var w: Node3D = ev["root"]
	root.add_child(w)
	var sk: Skeleton3D = null
	for n in _all(w):
		if n is Skeleton3D and n.get_bone_count() == 119:
			sk = n
			break
	if sk == null:
		print("M no leon skeleton")
		quit()
		return
	var head: Transform3D = sk.get_bone_global_pose(64)
	var _hi: Transform3D = head.affine_inverse()
	var meshes := 0
	for n in _all(w):
		if not (n is MeshInstance3D):
			continue
		var mi: MeshInstance3D = n
		if mi.skeleton.is_empty():
			continue
		if mi.get_node_or_null(mi.skeleton) != sk:
			continue
		var m: Mesh = mi.mesh
		if m == null:
			continue
		meshes += 1
		var bc: int = m.get_blend_shape_count()
		var names := PackedStringArray()
		for i in mini(bc, 12):
			names.append(m.get_blend_shape_name(i))
		print("M node=%s surfs=%d shapes=%d names=%s" % [String(mi.name), m.get_surface_count(), bc, "|".join(names)])
		if meshes >= 10:
			break
	print("M leon_meshes=%d" % meshes)
	quit()
