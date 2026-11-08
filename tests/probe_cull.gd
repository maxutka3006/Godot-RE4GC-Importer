extends SceneTree
## Why do the 13 copies of the 35.8 x 4.4 x 17.0 mesh not draw with their own material?
## Prints the material cull mode of every mesh in Block01, and for the 13 big ones the work
## number plus the SMX cull field the game would use, so the two can be compared directly.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var res: Dictionary = RS.build(st, {"block": 1, "textures": true})
	var root: Node3D = res.root
	get_root().add_child(root)
	print("C ok=%s tris=%d" % [str(res.get("ok", false)), int(res.stats.get("triangles", 0))])
	var blocks: Array = st.get("blocks", [])
	print("C blocks=%d" % blocks.size())
	var by_name := {}
	for b in blocks:
		if not (b is Dictionary):
			continue
		var bd: Dictionary = b
		var bn := int(bd.get("block", -1))
		var smd: Dictionary = bd.get("smd", {})
		var i := 0
		for w in smd.get("works", []):
			var wd: Dictionary = w
			by_name["w%03d" % i] = {"blk": bn, "no": int(wd.get("work_no", -1)), "bin": int(wd.get("bin", -1))}
			i += 1
	var smx: Dictionary = (st.get("smx", {}) as Dictionary).get("works", {})
	var hist := {}
	var big: Array = []
	for mi in _meshes(root):
		var m: Mesh = mi.mesh
		if m == null or m.get_surface_count() == 0:
			continue
		var mat := m.surface_get_material(0) as StandardMaterial3D
		var cm := -1
		var tr := -1
		if mat != null:
			cm = int(mat.cull_mode)
			tr = int(mat.transparency)
		hist[cm] = int(hist.get(cm, 0)) + 1
		var sz := m.get_aabb().size
		if absf(sz.x - 35.8) < 1.0 and absf(sz.z - 17.0) < 1.5:
			big.append({"name": str(mi.name), "cull": cm, "trans": tr, "size": sz})
	print("C cull hist=%s" % str(hist))
	print("C big=%d" % big.size())
	for row in big:
		var nm := str(row["name"])
		var info: Dictionary = by_name.get(nm, {})
		var no := int(info.get("no", -1))
		var sc := -1
		if smx.has(no):
			sc = int((smx[no] as Dictionary).get("cull", -1))
		print("B %s cull=%d trans=%d size=%s blk=%d bin=%d work_no=%d smx_cull=%d" % [
			nm, int(row["cull"]), int(row["trans"]), str(row["size"]),
			int(info.get("blk", -1)), int(info.get("bin", -1)), no, sc])
	print("B done")


func _meshes(n: Node) -> Array:
	var out: Array = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out
