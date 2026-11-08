extends SceneTree
## The SMD body starts at 0x20 in each .dat, so every table offset must be read from the slice.
## This dumps the raw TPL table words and walks each entry that looks like a palette, so the real
## palettes of the room are found instead of only the dummy at entry 0.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const DIR := "res://../re4data/St1/"


func _walk(body: PackedByteArray, label: String) -> void:
	var smd: Dictionary = SL.parse_csmd(body)
	if not smd.get("ok", false):
		print("%s bad: %s" % [label, String(smd.get("error", ""))])
		return
	var tbl: int = int(smd.get("tpl_table", 0))
	var ids: Dictionary = {}
	var flags: Dictionary = {}
	var binids: Dictionary = {}
	for w in smd.get("works", []):
		ids[int(w["tpl"])] = int(ids.get(int(w["tpl"]), 0)) + 1
		binids[int(w["bin"])] = int(binids.get(int(w["bin"]), 0)) + 1
		flags[int(w["flags"])] = int(flags.get(int(w["flags"]), 0)) + 1
	print("%s nModel=%d tpl=%x tplIds=%s binIds=%s flags=%s" % [label, int(smd.get("n_model", 0)), tbl,
			str(ids), str(binids), str(flags)])
	if tbl <= 0:
		return
	var words := ""
	for i in 10:
		if tbl + (i + 1) * 4 <= body.size():
			words += "%x " % P.be_u32(body, tbl + i * 4)
	print("  words %s" % words)
	for i in 10:
		if tbl + (i + 1) * 4 > body.size():
			break
		var rel: int = P.be_u32(body, tbl + i * 4)
		var base: int = tbl + rel
		if rel < 4 or base + 12 > body.size():
			continue
		if P.be_u32(body, base) != 0x0020AF30:
			continue
		var n: int = P.be_u32(body, base + 4)
		print("  pal %d rel=%x n=%d" % [i, rel, n])


func _initialize() -> void:
	for i in 5:
		var f := FileAccess.open(DIR + "r100_%02d.dat" % i, FileAccess.READ)
		if f == null:
			continue
		var data: PackedByteArray = f.get_buffer(f.get_length())
		f.close()
		_walk(data.slice(0x20, data.size()), "DAT%d" % i)
	quit()
