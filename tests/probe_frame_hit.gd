extends SceneTree
## What stands in front of the cut-1 camera: every mesh within 8 m of it, with the transparency
## mode, cull mode, size and distance, sorted near to far. The frame is still filled with slabs, and
## this says which nodes they are before another guess.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const FRAME := 575
const FPS := 29.97


func _initialize() -> void:
	_go()


func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "texrender": false, "sound": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = ev.get("player")
	if ap != null:
		ap.speed_scale = 0.0
		ap.seek(float(FRAME) / FPS, true)
		ap.seek(float(FRAME) / FPS, true)
	var cam: Camera3D = ev.get("camera")
	if cam == null:
		for c in _all(root):
			if c is Camera3D:
				cam = c
				break
	if cam == null:
		print("H no camera")
		return
	var cp: Vector3 = cam.global_position
	var inv: Transform3D = cam.global_transform.affine_inverse()
	print("H cam pos=", cp.snapped(Vector3(0.001, 0.001, 0.001)),
			" fwd=", (-cam.global_transform.basis.z).snapped(Vector3(0.01, 0.01, 0.01)))
	var rows: Array = []
	var meshes: Array = []
	_collect(rn, meshes)
	for mi in meshes:
		var aabb: AABB = mi.global_transform * mi.get_aabb()
		var c: Vector3 = aabb.get_center()
		var d: float = (c - cp).length()
		if d > 8.0:
			continue
		# does the box contain the camera, and is its centre in front of the lens?
		var inside: bool = aabb.has_point(cp)
		var local: Vector3 = inv * c
		var front: bool = local.z < 0.0
		var tex := "-"
		var mode := "?"
		var cull := "?"
		var cmat: StandardMaterial3D = null
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			cmat = mi.mesh.surface_get_material(0) as StandardMaterial3D
			if mi.get_surface_override_material_count() > 0 and mi.get_surface_override_material(0) != null:
				cmat = mi.get_surface_override_material(0) as StandardMaterial3D
		if cmat != null:
			tex = cmat.albedo_texture.resource_path.get_file() if cmat.albedo_texture != null else "none"
			mode = str(cmat.transparency)
			cull = str(cmat.cull_mode)
		rows.append({"d": d, "name": String(mi.name), "par": String(mi.get_parent().name),
				"size": aabb.size.snapped(Vector3(0.01, 0.01, 0.01)), "inside": inside,
				"front": front, "mode": mode, "cull": cull, "tex": tex,
				"surf": mi.mesh.get_surface_count() if mi.mesh != null else 0})
	rows.sort_custom(func(a, b): return a["d"] < b["d"])
	for r in rows:
		print("H ", r["name"], " <", r["par"], "> d=", snappedf(r["d"], 0.01),
				" size=", r["size"], " surf=", r["surf"],
				" inside=", r["inside"], " front=", r["front"],
				" mode=", r["mode"], " cull=", r["cull"], " tex=", r["tex"])


func _all(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out
