extends SceneTree
## Where the aggregate SMD stops holding real records: a sane placement is a finite position well
## under a kilometre, so the first record that is not marks the end of the work area.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const DIR := "/home/user/workspace/re4data/St1"


func _sane(w: Dictionary) -> bool:
	var p: Vector3 = w["pos"]
	return is_finite(p.x) and is_finite(p.y) and is_finite(p.z) and p.length() < 2.0e6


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
		var last_sane := -1
		var first_bad := -1
		for i in range(ws.size()):
			if _sane(ws[i]):
				last_sane = i
			elif first_bad < 0:
				first_bad = i
		print("B n_model=%d groups=%s count=%d first_bad=%d last_sane=%d" % [
			int(r.get("n_model", 0)), str(r.get("groups", [])), ws.size(), first_bad, last_sane])
		for i in range(0, mini(18, ws.size())):
			var w: Dictionary = ws[i]
			print("B i=%d sane=%s work_no=0x%02x pos=%s" % [
				i, str(_sane(w)), int(w["work_no"]), str(w["pos"])])
		var n_zero := 0
		for w in ws:
			if int(w["work_no"]) == 0:
				n_zero += 1
		print("B work_no_zero=%d of %d" % [n_zero, ws.size()])
		break
	quit()
