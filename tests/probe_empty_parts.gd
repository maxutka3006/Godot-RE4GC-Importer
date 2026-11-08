extends SceneTree
## Every surface that lands on one of the four empty palettes: which part flags it carries, what
## its alpha texture is, and how much geometry it covers. If the alpha texture is a valid one, the
## leaves can still be cut out even with no colour, so this decides the fallback.

const SL = preload("res://re4/StageLoader.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const P = preload("res://re4/RE4BinaryParser.gd")

const DAS := "res://../re4data/St1/r100.das"
const EMPTY := [9, 14, 16, 18]


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var tally := {}
	var parts := 0
	for block in st.get("blocks", []):
		var data: PackedByteArray = FileAccess.get_file_as_bytes(str(block["path"]))
		var body: Dictionary = P.parse_container(data, str(block["path"]).get_file())
		var bdata: PackedByteArray = data
		if body.get("ok", false):
			for it in body["entries"]:
				if it["tag"] == "SMD":
					bdata = it["data"]
					break
		for b in block.get("bins", []):
			if not b.get("ok", false):
				continue
			var raw: PackedByteArray = bdata.slice(int(b["offset"]), int(b["offset"]) + int(b["size"]))
			var m: Dictionary = MB.parse(raw)
			if not m.ok:
				continue
			for p in m.parts:
				var tid := int(p.get("tex_id", -1))
				if not EMPTY.has(tid):
					continue
				parts += 1
				var key := "tex=%d flags=0x%02X alpha=%d bump=%d" % [tid, int(p.get("flags", 0)),
						int(p.get("alpha_tex", -1)), int(p.get("bump_tex", -1))]
				tally[key] = int(tally.get(key, 0)) + 1
	print("EMPTYPARTS total=%d" % parts)
	var keys: Array = tally.keys()
	keys.sort()
	for k in keys:
		print("  %-40s %d" % [String(k), int(tally[k])])
	quit()
