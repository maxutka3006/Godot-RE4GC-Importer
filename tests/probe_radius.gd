extends SceneTree
## The eight biggest placed meshes are 43-56 m slabs carrying the four filler textures, and they
## render black. cSmdWork keeps a radius at 0x28 that the game uses for its own bounds test: if the
## built mesh is far bigger than that radius, the transform or the scale is the importer's fault; if
## it matches, the size is the game's own and only the shading is left to blame.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

const DAS := "res://../re4data/St1/r100.das"
const WATCH := [20, 63, 36, 37, 48, 44, 34, 18, 26, 41, 93, 94, 95, 58]


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	var meshes := {}
	_walk(res["root"], meshes)
	var works := {}
	for blk in st.get("blocks", []):
		for w in blk.get("smd", {}).get("works", []):
			works[int(w["index"])] = w
	for sm in RS._das_smds(st):
		for w in sm.get("smd", {}).get("works", []):
			if not works.has(int(w["index"])):
				works[int(w["index"])] = w
	print("WORKS recs=%d meshes=%d" % [works.size(), meshes.size()])
	for i in WATCH:
		var w: Dictionary = works.get(i, {})
		if w.is_empty():
			continue
		var diag: float = float(meshes.get("w%03d" % i, {}).get("diag", 0.0))
		var r_mm: float = float(w.get("radius", 0.0))
		var r_m: float = r_mm / 1000.0
		var sc: Vector3 = w["scale"]
		print("W%03d diag=%6.1f r=%7.1fmm ratio=%5.2f scale=(%.2f,%.2f,%.2f) tpl=%d bin=%d flag=%d pos=(%.1f,%.1f,%.1f)" % [
			i, diag, r_mm, (diag * 0.5) / maxf(0.001, r_m), sc.x, sc.y, sc.z,
			int(w["tpl"]), int(w["bin"]), int(w["flag"]), w["pos"].x, w["pos"].y, w["pos"].z])
	quit()


func _walk(n: Node, out: Dictionary) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var mi: MeshInstance3D = n
		out[String(mi.name)] = {"diag": mi.mesh.get_aabb().size.length()}
	for c in n.get_children():
		_walk(c, out)
