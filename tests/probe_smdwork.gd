extends SceneTree
## Which records of r100's aggregate SMD carry the absurd coordinates: the work_no histogram and
## the five farthest records say whether the outliers are unused slots or real placements.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const DIR := "/home/user/workspace/re4data/St1"


func _initialize() -> void:
	var g: Dictionary = P.open_container(DIR + "/r100.das")
	for it in g.get("entries", []):
		if str(it.get("tag", "")) != "SMD":
			continue
		var d: PackedByteArray = it["data"]
		if d.size() > 400000:
			continue
		var r: Dictionary = SL.parse_csmd(d)
		var ws: Array = r.get("works", [])
		var hist: Dictionary = {}
		var far: Array = []
		for w in ws:
			var wn := int(w["work_no"])
			hist[wn] = int(hist.get(wn, 0)) + 1
			var v: Vector3 = w["pos"]
			far.append({"i": int(w["index"]), "wn": wn, "d": v.length(), "p": v,
				"bin": int(w["bin"]), "fl": int(w["flags"])})
		print("W works=%d groups=%s" % [ws.size(), str(r.get("groups", []))])
		var keys: Array = hist.keys()
		keys.sort()
		for k in keys:
			print("W work_no=0x%02x n=%d" % [int(k), int(hist[k])])
		far.sort_custom(func(a, b): return float(a["d"]) > float(b["d"]))
		for i in range(mini(5, far.size())):
			var f: Dictionary = far[i]
			print("W far i=%d work_no=0x%02x dist=%.1f pos=%s bin=%d flags=0x%x" % [
				int(f["i"]), int(f["wn"]), float(f["d"]), str(f["p"]), int(f["bin"]), int(f["fl"])])
		# the same for a block file, as a control
		break
	quit()
