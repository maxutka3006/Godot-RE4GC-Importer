extends SceneTree
## Does r100 hold the ground r101 is missing? Builds r100 with its five .dat blocks, walks every
## MeshInstance3D and takes its world AABB, then keeps the flat and wide ones and checks whether
## they land over the r101 collision floor.
##
## The floor box is the one measured from r101's SAT (probe_r101_sat2): 106 floor polygons at
## x -53.5..42.4, z -40.1..40.1, y 0..9. Both rooms are village areas and are streamed without a
## teleport between them, so the two coordinate spaces are taken as shared.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const DIR := "/home/user/workspace/re4data/St1/"

# r101 collision floor, from probe_r101_sat2.
const FLOOR := {"x0": -53.5, "x1": 42.4, "z0": -40.1, "z1": 40.1}

const FLAT_MAX_Y := 3.0
const WIDE_MIN := 20.0


func _initialize() -> void:
	await _run()
	quit()


func _run() -> void:
	var st: Dictionary = SL.load_stage(DIR + "r100.das")
	print("D stage ok=%s blocks=%d" % [st.get("ok", false), int(st.get("blocks", []).size())])
	var res: Dictionary = RS.build(st, {"build_meshes": true, "textures": false, "empty_grey": false,
			"script_models": false, "lights": false, "fog": false})
	if not res.get("ok", false):
		print("D build failed: ", res.get("error", ""))
		return
	var root: Node3D = res["root"]
	get_root().add_child(root)
	var all_lo := Vector3(1e9, 1e9, 1e9)
	var all_hi := Vector3(-1e9, -1e9, -1e9)
	var flat := 0
	var over := 0
	for mi in _meshes(root):
		var bb: AABB = mi.mesh.get_aabb()
		var lo := Vector3(1e9, 1e9, 1e9)
		var hi := Vector3(-1e9, -1e9, -1e9)
		for i in 8:
			var p: Vector3 = mi.global_transform * bb.get_endpoint(i)
			lo = lo.min(p)
			hi = hi.max(p)
		all_lo = all_lo.min(lo)
		all_hi = all_hi.max(hi)
		var sz: Vector3 = hi - lo
		if sz.y > FLAT_MAX_Y:
			continue
		if maxf(sz.x, sz.z) < WIDE_MIN:
			continue
		flat += 1
		var ox: float = minf(hi.x, FLOOR.x1) - maxf(lo.x, FLOOR.x0)
		var oz: float = minf(hi.z, FLOOR.z1) - maxf(lo.z, FLOOR.z0)
		var hit: bool = ox > 0.0 and oz > 0.0
		if hit:
			over += 1
		print("G %s %s size=(%.1f x %.1f x %.1f) x=(%.1f..%.1f) z=(%.1f..%.1f) y=%.1f | over=%s %.1fx%.1f" % [
			mi.name, "OVER" if hit else "--", sz.x, sz.y, sz.z, lo.x, hi.x, lo.z, hi.z, lo.y,
			str(hit), maxf(ox, 0.0), maxf(oz, 0.0)])
	print("F meshes=%d flat_wide=%d overlapping_floor=%d" % [_meshes(root).size(), flat, over])
	print("B r100 world x=(%.1f..%.1f) y=(%.1f..%.1f) z=(%.1f..%.1f)" % [
		all_lo.x, all_hi.x, all_lo.y, all_hi.y, all_lo.z, all_hi.z])
	print("B r101 floor x=(%.1f..%.1f) z=(%.1f..%.1f)" % [FLOOR.x0, FLOOR.x1, FLOOR.z0, FLOOR.z1])


func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D and n.mesh != null:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out
