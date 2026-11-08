extends SceneTree
## Per block: how many works place, how many bins they reference, what those bins hold when
## parsed straight from the .dat, and the triangle sum that should reach the scene. If the sum
## matches the built count the geometry is all there and the drop is in placement; if the sum is
## much larger, parts are being lost while building.
const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(PATH)
	var blocks: Array = st.get("blocks", [])
	print("N blocks=%d" % blocks.size())
	if blocks.is_empty():
		quit()
		return
	print("N keys=%s" % str((blocks[0] as Dictionary).keys()))
	var grand := 0
	for blk in blocks:
		var b: Dictionary = blk
		var works: Array = b.get("works", [])
		var bins: Dictionary = b.get("bins", {})
		var data: PackedByteArray = b.get("data", PackedByteArray())
		var used := {}
		var placed := 0
		for w in works:
			if int(w.get("work_no", 255)) == SL.WORK_NO_UNUSED:
				continue
			var bid := int(w.get("bin", -1))
			if not bins.has(bid):
				continue
			placed += 1
			used[bid] = int(used.get(bid, 0)) + 1
		var sum := 0
		var bad := 0
		var parts_sum := 0
		var worst := 0
		for bid in used.keys():
			var h: Dictionary = bins[bid]
			var off := int(h.get("offset", 0))
			var sz := int(h.get("size", 0))
			var raw: PackedByteArray = data.slice(off, off + sz)
			var m: Dictionary = MB.parse(raw)
			if not m.get("ok", false):
				bad += 1
				continue
			var t := MB.triangle_count(m)
			parts_sum += (m["parts"] as Array).size()
			worst = maxi(worst, t)
			sum += t * int(used[bid])
		grand += sum
		print("N block=%d works=%d placed=%d bins_used=%d bad=%d parts=%d max_tris=%d sum_tris=%d bytes=%d" % [
				int(b.get("index", -1)), works.size(), placed, used.size(), bad, parts_sum, worst,
				sum, data.size()])
	var r: Dictionary = RS.build(st, {"room_works": false, "script_models": false,
			"etc_models": false})
	print("N built tris=%d placed=%d meshes=%d" % [int(r.stats.triangles),
			int(r.stats.placed), int(r.stats.meshes)])
	print("N grand=%d" % grand)
	print("N done")
	quit()
