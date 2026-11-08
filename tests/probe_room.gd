extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const MB = preload("res://re4/MeshBuilder.gd")

func _initialize() -> void:
	var stage: Dictionary = SL.load_stage("res://../re4data/St1/r100.das")
	print("stage ok=", stage.get("ok", false), " err=", stage.get("error", ""))
	var blks: Array = stage.get("blocks", [])
	for b in blks:
		var smd: Dictionary = b["smd"]
		var works: Array = smd["works"]
		if works.is_empty():
			continue
		var lo := Vector3(1e30, 1e30, 1e30)
		var hi := -lo
		var scales := {}
		for w in works:
			var p: Vector3 = w["pos"]
			lo = Vector3(minf(lo.x, p.x), minf(lo.y, p.y), minf(lo.z, p.z))
			hi = Vector3(maxf(hi.x, p.x), maxf(hi.y, p.y), maxf(hi.z, p.z))
			var k := str(w["scale"])
			scales[k] = int(scales.get(k, 0)) + 1
		print("block %d: works %d | pos x %.1f..%.1f y %.1f..%.1f z %.1f..%.1f (mm)" % [
			int(b["block"]), works.size(), lo.x, hi.x, lo.y, hi.y, lo.z, hi.z])
		print("   размеры в mm: %.0f x %.0f x %.0f -> метров %.1f x %.1f x %.1f" % [
			hi.x - lo.x, hi.y - lo.y, hi.z - lo.z, (hi.x - lo.x) / 1000.0,
			(hi.y - lo.y) / 1000.0, (hi.z - lo.z) / 1000.0])
		print("   scale: ", scales)
	# первый меш: размеры до и после масштаба записи
	var res: Dictionary = RS.build(stage, {"textures": true})
	print("build ok=", res.get("ok", false), " stats=", res.get("stats", {}))
	var root: Node3D = res["root"]
	var total := AABB()
	var first := true
	var mi_count := 0
	for c in root.get_children():
		for mi in c.get_children():
			if mi is MeshInstance3D:
				var a: AABB = mi.get_aabb()
				var t: Transform3D = mi.transform
				var wa: AABB = t * a
				if first:
					total = wa
					first = false
				else:
					total = total.merge(wa)
				mi_count += 1
				if mi_count <= 4:
					print("  ", mi.name, " | локальный AABB S=", a.size, " | мир S=", wa.size, " | pos=", wa.position)
	print("мешей ", mi_count)
	var with_tex := 0
	for c in root.get_children():
		for mi in c.get_children():
			if mi is MeshInstance3D and mi.mesh != null:
				for si in mi.mesh.get_surface_count():
					var mat = mi.mesh.surface_get_material(si)
					if mat is StandardMaterial3D and mat.albedo_texture != null:
						with_tex += 1
						break
	print("мешей с текстурой: ", with_tex)
	# союз AABB, если рекордный scale не применять
	var tot2 := AABB()
	var f2 := true
	for c in root.get_children():
		for mi in c.get_children():
			if mi is MeshInstance3D:
				var t: Transform3D = mi.transform
				t.basis = Basis.IDENTITY
				var wa: AABB = t * mi.get_aabb()
				if f2:
					tot2 = wa
					f2 = false
				else:
					tot2 = tot2.merge(wa)
	print("без рекордного scale: P=", tot2.position, " S=", tot2.size)
	print("общий AABB: P=", total.position, " S=", total.size)
	root.free()
	quit(0)
