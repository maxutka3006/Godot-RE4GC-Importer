extends SceneTree
## Lists the r101 ETM archive and maps every ETS id to the bin/tpl pair the game would load.
## Item key of parse_etm is "label", not "name".
const P = preload("res://re4/RE4BinaryParser.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	var das: Dictionary = P.open_container(PATH)
	if not das.get("ok", false):
		print("D open failed ", das.get("error", ""))
		quit()
		return
	var etm := PackedByteArray()
	var ets := PackedByteArray()
	for it in das.get("entries", []):
		if it["tag"] == "ETM":
			etm = it["data"]
		elif it["tag"] == "ETS":
			ets = it["data"]
	print("D etm bytes=", etm.size(), " ets bytes=", ets.size())
	var arc: Dictionary = P.parse_etm(etm)
	print("D etm ok=", arc.get("ok"), " files=", arc.get("count"), " err=", arc.get("error", ""))
	var names := {}
	for it in arc.get("items", []):
		names[it["label"]] = int(it["data"].size())
		print("D file %-16s %d" % [it["label"], int(it["data"].size())])
	var n: int = P.be_u32(ets, 0)
	print("D ets num=", n)
	var used := {}
	for i in n:
		var o: int = 0x14 + i * 0x28
		var ident: int = P.be_u16(ets, o + 36)
		if ident < 0x68:
			used[ident] = int(used.get(ident, 0)) + 1
	for ident in used:
		var cands: Array = []
		for c in ["et%02x00.bin" % ident, "et%02x01.bin" % ident, "et%02x02.bin" % ident, "et%04x.bin" % ident]:
			if names.has(c):
				cands.append(c)
		var tpls: Array = []
		for c in ["et%02x00.tpl" % ident, "et%02x.tpl" % ident, "et%02x01.tpl" % ident]:
			if names.has(c):
				tpls.append(c)
		print("D id %#04x x%d -> %s | %s" % [ident, used[ident], str(cands), str(tpls)])
	quit()
