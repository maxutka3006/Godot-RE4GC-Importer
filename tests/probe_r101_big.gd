extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const DAS = "/home/user/workspace/re4data/St1/r101.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true})
	var holder: Node3D = res["root"]
	root.add_child(holder)
	for i in 3:
		await process_frame
	var acc: Array = []
	_walk(holder, acc)
	acc.sort_custom(func(a, b): return a["area"] > b["area"])
	print("MESHES %d" % acc.size())
	for i in mini(12, acc.size()):
		var r: Dictionary = acc[i]
		print("BIG %s area=%.0f size=(%.1f,%.1f,%.1f) centre=(%.1f,%.1f,%.1f) surf=%d tex=%d" % [
				r["name"], r["area"], r["size"].x, r["size"].y, r["size"].z,
				r["centre"].x, r["centre"].y, r["centre"].z, r["surf"], r["tex"]])
	var _c := Vector3(0.0, 0.0, 0.0)
	print("DONE")
	quit()

func _walk(n: Node, acc: Array) -> void:
	if n is MeshInstance3D:
		var mi: MeshInstance3D = n
		if mi.mesh != null:
			var b: AABB = mi.global_transform * mi.mesh.get_aabb()
			var s: int = mi.mesh.get_surface_count()
			var t: int = 0
			for k in s:
				var m: Material = mi.mesh.surface_get_material(k)
				if m is BaseMaterial3D and (m as BaseMaterial3D).albedo_texture != null:
					t += 1
			acc.append({"name": String(mi.name), "area": b.size.x * b.size.z, "size": b.size,
					"centre": b.get_center(), "surf": s, "tex": t})
	for ch in n.get_children():
		_walk(ch, acc)
