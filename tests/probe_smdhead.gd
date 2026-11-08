extends SceneTree
## The aggregate SMD of r100 parses into nonsense: this dumps the header bytes of both rooms'
## SMD entries side by side, so the field where they part is visible.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const DIR := "/home/user/workspace/re4data/St1"


func _initialize() -> void:
	for n in ["r101.das", "r100.das"]:
		var g: Dictionary = P.open_container(DIR + "/" + n)
		if not g.get("ok", false):
			print("H %s open_fail" % n)
			continue
		for it in g.get("entries", []):
			if str(it.get("tag", "")) != "SMD":
				continue
			var d: PackedByteArray = it["data"]
			print("H %s smd_bytes=%d" % [n, d.size()])
			var hex := ""
			for i in range(0, 0x40):
				hex += "%02x" % d[i]
			print("H head %s" % hex)
			print("H ver=0x%02x flag=0x%02x n_model=%d bin=0x%x tpl=0x%x mot=0x%x" % [
				d[0], d[1], P.be_u16(d, 0x02), P.be_u32(d, 0x04),
				P.be_u32(d, 0x08), P.be_u32(d, 0x0C)])
			var r: Dictionary = SL.parse_csmd(d)
			print("H parsed ok=%s works=%d err=%s" % [
				str(r.get("ok", false)), (r.get("works", []) as Array).size(), str(r.get("error", ""))])
			var ws: Array = r.get("works", [])
			for i in range(mini(3, ws.size())):
				var w: Dictionary = ws[i]
				print("H   w%d pos=%s bin=%d tpl=%d work_no=0x%02x" % [
					i, str(w["pos"]), w["bin"], w["tpl"], w["work_no"]])
	quit()
