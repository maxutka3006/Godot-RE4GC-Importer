extends SceneTree
## Why the room is nearly black from outside while the overhead shot is bright: measures the
## vertex colours (GX modulates the albedo with them) and the average surface normal, which says
## whether the sun reaches the geometry at all.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")

const DAS := "res://../re4data/St1/r100.das"


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var r: Dictionary = RS.build(st, {"build_meshes": true, "textures": false})
	if not r.get("ok", false):
		print("FAIL ", r.get("error", ""))
		quit()
		return
	var root: Node3D = r.root
	var nsurf := 0
	var csum := Vector3.ZERO
	var cmin := 9.0
	var cmax := -1.0
	var dark := 0
	var up := 0
	var down := 0
	var nsum := Vector3.ZERO
	for mi in _meshes(root):
		var m: Mesh = (mi as MeshInstance3D).mesh
		for si in m.get_surface_count():
			var a: Array = m.surface_get_arrays(si)
			nsurf += 1
			var cols = a[Mesh.ARRAY_COLOR]
			if cols != null and cols.size() > 0:
				var s := Vector3.ZERO
				for c in cols:
					s += Vector3(c.r, c.g, c.b)
					var pk := maxf(c.r, maxf(c.g, c.b))
					cmin = minf(cmin, pk)
					cmax = maxf(cmax, pk)
				s /= float(cols.size())
				csum += s
				if s.length() < 0.05:
					dark += 1
			var nrm = a[Mesh.ARRAY_NORMAL]
			if nrm != null and nrm.size() > 0:
				var ns := Vector3.ZERO
				for v in nrm:
					ns += v
				ns /= float(nrm.size())
				nsum += ns.normalized()
				if ns.y > 0.3:
					up += 1
				elif ns.y < -0.3:
					down += 1
	print("COL surfaces=%d avgcol=%s minpeak=%.3f maxpeak=%.3f dark=%d up=%d down=%d avgnrm=%s"
			% [nsurf, str(csum / maxf(1.0, float(nsurf))), cmin, cmax, dark, up, down,
			str(nsum.normalized())])
	quit()


func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out
