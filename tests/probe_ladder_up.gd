extends SceneTree
## Are the ladders standing after the -110 deg part tilt? Prints the world-space extents of each
## ladder node: a standing ladder is ~4.4 m tall and ~0.12 m thick, a flat one the other way round.
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	var stage: Dictionary = SL.load_stage(DAS)
	var res: Dictionary = RS.build(stage, {"textures": true, "etc_models": true})
	var root: Node3D = res.root
	var n := 0
	for mi in _all(root):
		if not (mi is MeshInstance3D):
			continue
		var nm := String(mi.name)
		if nm.begins_with("et06_") or nm.begins_with("et08_"):
			var b: Basis = mi.transform.basis
			var sz: Vector3 = mi.get_aabb().size
			var ext := Vector3(
				absf(b.x.x) * sz.x + absf(b.y.x) * sz.y + absf(b.z.x) * sz.z,
				absf(b.x.y) * sz.x + absf(b.y.y) * sz.y + absf(b.z.y) * sz.z,
				absf(b.x.z) * sz.x + absf(b.y.z) * sz.y + absf(b.z.z) * sz.z)
			print("L %s world=(%.2f x %.2f x %.2f)" % [nm, ext.x, ext.y, ext.z])
			n += 1
	print("L ladders=%d" % n)
	quit()


func _all(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out
