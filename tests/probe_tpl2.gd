extends SceneTree
## Dumps what the per-block texture table really points at: the cSmd header of each block, the
## u32 offsets of the tpl table, and the first bytes each of them lands on.

const SL = preload("res://re4/StageLoader.gd")
const P = preload("res://re4/RE4BinaryParser.gd")
const TP = preload("res://re4/TplTexture.gd")

const DAS := "res://../re4data/St1/r100.das"


func _hex(d: PackedByteArray, off: int, n: int) -> String:
	var out := ""
	for i in range(n):
		if off + i >= d.size():
			break
		out += "%02x" % d[off + i]
	return out


func _init_body(path: String) -> PackedByteArray:
	var data: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var body: Dictionary = P.parse_container(data, path.get_file())
	if body.get("ok", false):
		for it in body["entries"]:
			if it["tag"] == "SMD":
				return it["data"]
	return data


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	for b in st.get("blocks", []):
		var bdata: PackedByteArray = _init_body(str(b["path"]))
		print("BLOCK %02d body=%d bytes hdr=%s" % [int(b["block"]), bdata.size(), _hex(bdata, 0, 16)])
		var tpl_table: int = int(b["smd"].get("tpl_table", 0))
		var mot_table: int = int(b["smd"].get("mot_table", 0))
		print("  tpl_table=%x mot_table=%x" % [tpl_table, mot_table])
		if tpl_table <= 0:
			continue
		var n := 8
		var offs := []
		for i in range(n):
			offs.append(int(P.be_u32(bdata, tpl_table + i * 4)))
		print("  raw offs %s" % str(offs))
		for i in range(n):
			var o: int = tpl_table + offs[i] if offs[i] > 0 else -1
			var head := _hex(bdata, o, 16) if o >= 0 and o < bdata.size() else "-"
			print("   tpl[%d] -> %x  %s" % [i, o, head])
		break
	quit()
