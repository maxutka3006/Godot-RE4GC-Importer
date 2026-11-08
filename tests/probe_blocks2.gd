extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

func _bb(recs: Array) -> AABB:
	var b := AABB()
	var first := true
	for r in recs:
		var p: Vector3 = (r["pos"] as Vector3) * 0.001
		if first:
			b = AABB(p, Vector3.ZERO)
			first = false
		else:
			b = b.expand(p)
	return b

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var i := 0
	var boxes: Array = []
	var names: Array = []
	var all: Array = []
	for bl in st.get("blocks", []):
		var smd: Dictionary = bl.get("smd", {})
		var w: Array = smd.get("works", [])
		var zero := 0
		for r in w:
			var p: Vector3 = r["pos"] as Vector3
			if p.length() < 1.0:
				zero += 1
		var bb := _bb(w) if w.size() > 0 else AABB()
		boxes.append(bb)
		names.append("block%d" % i)
		print("BLK block%d n=%d zero_pos=%d aabb=(%.1f,%.1f,%.1f)..(%.1f,%.1f,%.1f)" % [i, w.size(), zero,
			bb.position.x, bb.position.y, bb.position.z, bb.end.x, bb.end.y, bb.end.z])
		for r in w:
			all.append({"g": i, "p": (r["pos"] as Vector3) * 0.001})
		i += 1
	print("OVERLAP")
	for a in boxes.size():
		for c in range(a + 1, boxes.size()):
			var ia: AABB = (boxes[a] as AABB).intersection(boxes[c] as AABB)
			var vol: float = ia.size.x * ia.size.y * ia.size.z
			print("OV block%d/block%d vol=%.0f m3" % [a, c, vol])
	var near := 0
	for x in all.size():
		for y in range(x + 1, all.size()):
			if int(all[x]["g"]) == int(all[y]["g"]):
				continue
			if (all[x]["p"] as Vector3).distance_to(all[y]["p"] as Vector3) < 1.0:
				near += 1
	print("NEAR cross-block pairs under 1 m: %d of %d" % [near, all.size()])
	print("DONE")
	quit()
