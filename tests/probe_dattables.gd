extends SceneTree
## Each r100_0X.dat is one SMD body with its own TPL offset table. This walks every entry of every
## table and reports how many textures each palette holds, so a real palette behind a TplId > 0 is
## not lost behind the dummy at entry 0.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const DIR := "res://../re4data/St1/"


func _walk(data: PackedByteArray, ofs: int, label: String) -> void:
	var smd: Dictionary = SL.parse_csmd(data.slice(ofs, data.size()))
	if not smd.get("ok", false):
		return
	var tbl: int = int(smd.get("tpl_table", 0))
	var ids: Dictionary = {}
	for w in smd.get("works", []):
		var tid := int(w.get("tpl_id", w.get("TplId", -1)))
		ids[tid] = int(ids.get(tid, 0)) + 1
	print("%s nModel=%d tpl=%x tplIds=%s" % [label, int(smd.get("n_model", 0)), tbl, str(ids)])
	for i in 16:
		if tbl <= 0 or tbl + (i + 1) * 4 > data.size():
			break
		var rel: int = P.be_u32(data, tbl + i * 4)
		var base: int = tbl + rel
		if rel < 4 or base + 12 > data.size():
			print("  TPL %d rel=%x OUT" % [i, rel])
			break
		var ver: int = P.be_u32(data, base)
		if ver != 0x0020AF30:
			print("  TPL %d rel=%x ver=%08x STOP" % [i, rel, ver])
			break
		var n: int = P.be_u32(data, base + 4)
		var darr: int = P.be_u32(data, base + 8)
		var sizes := ""
		if n > 0 and n < 80:
			var f: Dictionary = {}
			for k in n:
				var d: int = base + darr + k * 8
				if d + 8 > data.size():
					break
				var th_ofs: int = P.be_u32(data, d)
				if th_ofs == 0:
					continue
				var th: int = base + th_ofs
				if th + 12 > data.size():
					continue
				var fmt: int = P.be_u32(data, th + 4)
				f[fmt] = int(f.get(fmt, 0)) + 1
			sizes = " fmts=%s" % str(f)
		print("  TPL %d rel=%x base=%x n=%d darr=%x%s" % [i, rel, base, n, darr, sizes])


func _initialize() -> void:
	for i in 5:
		var path: String = DIR + "r100_%02d.dat" % i
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		var data: PackedByteArray = f.get_buffer(f.get_length())
		f.close()
		_walk(data, 0x20, "DAT%d" % i)
	quit()
