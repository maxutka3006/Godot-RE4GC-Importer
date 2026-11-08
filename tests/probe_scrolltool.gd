extends SceneTree
## The in-game Scroll Tool lists the runtime scroll objects by NO and shows ID / LIT_MASK / OT /
## FLAG / COL / TEX / POS / ANG / SCL. The user reads NO 089 as the ground of r100, so the records
## around that number have to be checked against what the importer actually builds: the record
## fields first, then the world box of the mesh it produces. A work whose horizontal extent dwarfs
## its height is the ground candidate; if 089 is not one of them, the numbering we use differs from
## the tool's or the record is placed wrongly.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")

func _initialize() -> void:
	var st: Dictionary = SL.load_stage("res://../re4data/St1/r100.das", {})
	# 1) the records themselves, straight from the block SMDs
	for bi in (st.get("blocks", []) as Array).size():
		var blk: Dictionary = st["blocks"][bi]
		var works: Array = blk["smd"]["works"]
		print("R%d block=%d n=%d" % [bi, int(blk["block"]), works.size()])
		for w in works:
			var idx := int(w["index"])
			if idx < 85 or idx > 95:
				continue
			if int(w["work_no"]) == SL.WORK_NO_UNUSED:
				print("W b%d i%d UNUSED" % [int(blk["block"]), idx])
				continue
			print("W b%d i%d no=%d bin=%d tpl=%d fl=%d pos=(%.2f,%.2f,%.2f) ang=(%.3f,%.3f,%.3f) scl=(%.2f,%.2f,%.2f)" % [
					int(blk["block"]), idx, int(w["work_no"]), int(w["bin"]), int(w["tpl"]),
					int(w.get("flags", 0)),
					(w["pos"] as Vector3).x, (w["pos"] as Vector3).y, (w["pos"] as Vector3).z,
					(w["ang"] as Vector3).x, (w["ang"] as Vector3).y, (w["ang"] as Vector3).z,
					(w["scale"] as Vector3).x, (w["scale"] as Vector3).y, (w["scale"] as Vector3).z])

	# 2) the built meshes: world box per work
	var res: Dictionary = RS.build(st, {"textures": false})
	var root: Node3D = res["root"]
	var flat: Array = []
	var total := 0
	for blk_node in root.get_children():
		for child in blk_node.get_children():
			if not (child is MeshInstance3D):
				continue
			total += 1
			var aabb: AABB = (child as MeshInstance3D).mesh.get_aabb()
			var world: AABB = (child as MeshInstance3D).transform * aabb
			var s: Vector3 = world.size
			var xz: float = maxf(s.x, s.z)
			var c: Vector3 = world.position + s * 0.5
			var ratio: float = s.y / maxf(xz, 0.001)
			flat.append({"n": "%s/%s" % [blk_node.name, (child as MeshInstance3D).name],
					"size": s, "c": c, "ratio": ratio, "xz": xz * minf(s.x, s.z)})
			if ratio < 0.12 and xz > 30.0:
				print("GROUND %s/%s size=(%.1f,%.1f,%.1f) at=(%.1f,%.1f,%.1f) ratio=%.3f" % [
						blk_node.name, (child as MeshInstance3D).name, s.x, s.y, s.z, c.x, c.y, c.z, ratio])
	print("TOTAL meshes=%d" % total)
	flat.sort_custom(func(a, b): return float(a["xz"]) > float(b["xz"]))
	for i in mini(6, flat.size()):
		var r: Dictionary = flat[i]
		var s2: Vector3 = r["size"]
		var c2: Vector3 = r["c"]
		print("TOP %s size=(%.1f,%.1f,%.1f) at=(%.1f,%.1f,%.1f) ratio=%.3f" % [
				String(r["n"]), s2.x, s2.y, s2.z, c2.x, c2.y, c2.z, float(r["ratio"])])
	root.free()
	quit()
