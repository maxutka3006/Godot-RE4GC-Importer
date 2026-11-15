extends SceneTree
## Vertex-colour alpha and material settings of every obm* mesh in the r120s00 event. The car glass
## may carry its opacity in the vertex colour rather than in the texture, and an opaque material
## drops that alpha, so the pane is drawn solid.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"


func _initialize() -> void:
	_go()


func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


func _vcol(mc: Mesh, si: int) -> String:
	var arr: Array = mc.surface_get_arrays(si)
	if arr.size() <= Mesh.ARRAY_COLOR:
		return "novcol"
	var cols = arr[Mesh.ARRAY_COLOR]
	if cols == null:
		return "novcol"
	var lo := 1.0
	var hi := 0.0
	for c in cols:
		lo = minf(lo, c.a)
		hi = maxf(hi, c.a)
	return "vcol.a=%.2f..%.2f n=%d" % [lo, hi, cols.size()]


func _go() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "sound": false})
	print("V ok=", ev.get("ok", false))
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var meshes: Array = []
	_collect(rn, meshes)
	print("V meshes=", meshes.size())
	for mi in meshes:
		var nm := String(mi.name)
		var pnm: String = String(mi.get_parent().name) if mi.get_parent() != null else ""
		if not (nm.begins_with("obm") or pnm.begins_with("obm")):
			continue
		nm = pnm + "/" + nm
		var mc: Mesh = mi.mesh
		if mc == null:
			continue
		var aabb: AABB = mc.get_aabb()
		print("V %s size=(%.2f,%.2f,%.2f) surf=%d" % [nm, aabb.size.x, aabb.size.y,
				aabb.size.z, mc.get_surface_count()])
		for si in mc.get_surface_count():
			var m: Material = mc.surface_get_material(si)
			var bm := m as BaseMaterial3D
			var mode := 0
			var use_vc := false
			if bm != null:
				mode = bm.transparency
				use_vc = bm.vertex_color_use_as_albedo
			print("V   s%d mode=%d vc=%s %s" % [si, mode, str(use_vc), _vcol(mc, si)])
	quit()
