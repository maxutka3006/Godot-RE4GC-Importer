extends SceneTree
## What the dark arc in the church shot actually is: the camera is placed exactly as shot m2_church,
## a grid of rays is fired across that part of the frame, and every hit names the work, the surface
## and the material that covers the pixel, so the band is identified instead of guessed at.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"
const W := 1152.0
const H := 648.0
const POS := Vector3(-8.0, 6.0, 22.0)
const LOOK := Vector3(-0.3, 7.0, 0.0)


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"textures": true, "sat_ground": true,
			"sat_ground_slopes": true, "sat_ground_tile": 8.0})
	var root: Node3D = res.root
	get_root().add_child(root)
	var meshes: Array = _all(root)
	print("A meshes=%d" % meshes.size())
	var f: Vector3 = (LOOK - POS).normalized()
	var r: Vector3 = f.cross(Vector3.UP).normalized()
	var u: Vector3 = r.cross(f).normalized()
	var tv: float = tan(deg_to_rad(35.0))
	var seen := {}
	var rays := 0
	var empties := 0
	for row in 6:
		var py: float = 370.0 + 22.0 * float(row)
		for col in 7:
			var px: float = 320.0 + 60.0 * float(col)
			var sx: float = (px / W) * 2.0 - 1.0
			var sy: float = 1.0 - (py / H) * 2.0
			var dir: Vector3 = (f + r * sx * tv * (W / H) + u * sy * tv).normalized()
			rays += 1
			var hit: Dictionary = _cast(meshes, POS, dir)
			if hit.is_empty():
				empties += 1
				continue
			var nm := str(hit["node"])
			if not seen.has(nm):
				seen[nm] = {"mi": hit["mi"], "surf": int(hit["surf"]), "n": 0,
						"px": "%d,%d" % [int(px), int(py)], "dist": float(hit["dist"])}
			seen[nm]["n"] = int(seen[nm]["n"]) + 1
	print("A rays=%d empty=%d hits=%d nodes=%d" % [rays, empties, rays - empties, seen.size()])
	var order: Array = seen.keys()
	order.sort_custom(func(a, b): return int(seen[a]["n"]) > int(seen[b]["n"]))
	for nm in order:
		var e: Dictionary = seen[nm]
		var mi: MeshInstance3D = e["mi"]
		var si: int = int(e["surf"])
		var mat: Material = mi.get_surface_override_material(si)
		if mat == null and mi.mesh != null:
			mat = mi.mesh.surface_get_material(si)
		var line := "A %s n=%d first=%s dist=%.2f" % [nm, int(e["n"]), e["px"], float(e["dist"])]
		if mi.mesh != null:
			var bb: AABB = mi.mesh.get_aabb()
			line += " size=(%.1f, %.1f, %.1f)" % [bb.size.x, bb.size.y, bb.size.z]
		if mat is BaseMaterial3D:
			var bm: BaseMaterial3D = mat
			var tx := "null"
			if bm.albedo_texture != null:
				tx = bm.albedo_texture.resource_path.get_file()
			line += " trans=%d scissor=%.2f alb=(%.2f, %.2f, %.2f) tex=%s rn=%s" % [
					bm.transparency, bm.alpha_scissor_threshold,
					bm.albedo_color.r, bm.albedo_color.g, bm.albedo_color.b, tx,
					bm.resource_name]
		print(line)
	print("A done")
	quit()


func _cast(meshes: Array, o: Vector3, d: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_d := 1e9
	for mi in meshes:
		var m: Mesh = mi.mesh
		if m == null:
			continue
		var inv: Transform3D = mi.global_transform.affine_inverse()
		var lo: Vector3 = inv * o
		var ld: Vector3 = inv.basis * d
		if not _box(m.get_aabb(), lo, ld):
			continue
		for si in m.get_surface_count():
			var arr: Array = m.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_INDEX or arr[Mesh.ARRAY_INDEX] == null:
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var k := 0
			while k + 2 < ix.size():
				var t := _tri(v[ix[k]], v[ix[k + 1]], v[ix[k + 2]], lo, ld)
				if t > 0.0:
					var d2: float = o.distance_to(mi.global_transform * (lo + ld * t))
					if d2 < best_d:
						best_d = d2
						best = {"node": mi.name, "surf": si, "mi": mi, "dist": d2}
				k += 3
	return best


func _box(b: AABB, o: Vector3, d: Vector3) -> bool:
	var t0 := -1e9
	var t1 := 1e9
	for a in 3:
		var lo: float = o[a]
		var dd: float = d[a]
		if absf(dd) < 1e-9:
			if lo < b.position[a] or lo > b.end[a]:
				return false
			continue
		var ta: float = (b.position[a] - lo) / dd
		var tb: float = (b.end[a] - lo) / dd
		if ta > tb:
			var sw := ta
			ta = tb
			tb = sw
		t0 = maxf(t0, ta)
		t1 = minf(t1, tb)
		if t0 > t1:
			return false
	return true


func _tri(a: Vector3, b: Vector3, c: Vector3, o: Vector3, d: Vector3) -> float:
	var e1: Vector3 = b - a
	var e2: Vector3 = c - a
	var p: Vector3 = d.cross(e2)
	var det: float = e1.dot(p)
	if absf(det) < 1e-9:
		return -1.0
	var inv := 1.0 / det
	var tv: Vector3 = o - a
	var uu: float = tv.dot(p) * inv
	if uu < 0.0 or uu > 1.0:
		return -1.0
	var q: Vector3 = tv.cross(e1)
	var vv: float = d.dot(q) * inv
	if vv < 0.0 or uu + vv > 1.0:
		return -1.0
	return e2.dot(q) * inv


func _all(n: Node) -> Array:
	var out := []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out += _all(c)
	return out
