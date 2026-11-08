extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const MB = preload("res://re4/MeshBuilder.gd")

func _initialize() -> void:
	var st: Dictionary = SL.load_stage("res://../re4data/St1/r100.das", {})
	var n_scaled := 0
	var n := 0
	for blk in st["blocks"]:
		for w in blk["works"]:
			var sc: Vector3 = w["scale"]
			n += 1
			if absf(sc.x - 1.0) < 0.01 and absf(sc.y - 1.0) < 0.01 and absf(sc.z - 1.0) < 0.01:
				continue
			n_scaled += 1
			var bin_id: int = int(w["bin"])
			var mesh: Dictionary = {}
			var bins: Array = blk.get("bins", [])
			if bin_id >= 0 and bin_id < bins.size():
				mesh = bins[bin_id]
			var sz := "?"
			var sh := -1
			if not mesh.is_empty() and mesh.has("parts"):
				sh = int(mesh.get("shift", -1))
				var arr: ArrayMesh = MB.to_array_mesh(mesh)
				if arr != null and arr.get_surface_count() > 0:
					var bb: AABB = arr.get_aabb()
					sz = str(bb.size.snapped(Vector3(0.01, 0.01, 0.01)))
			print("w%03d work=%d scale=%s bin=%d shift=%d местный=%s" % [int(w["index"]), int(w["work_no"]), str(sc), bin_id, sh, sz])
	print("всего записей ", n, ", с масштабом не 1: ", n_scaled)
	quit(0)
