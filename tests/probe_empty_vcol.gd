extends SceneTree
## Same walk as probe_empty_parts, but it also averages the vertex colours of those parts: if GX
## left real colours on the trees, an untextured part can still read as a forest instead of a grey
## blob, and that decides what the fallback material should use.

const SL = preload("res://re4/StageLoader.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const P = preload("res://re4/RE4BinaryParser.gd")

const DAS := "res://../re4data/St1/r100.das"
const EMPTY := [9, 14, 16, 18]


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var shown := 0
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
			for i in m.parts.size():
				var p: Dictionary = m.parts[i]
				if not EMPTY.has(int(p.get("tex_id", -1))):
					continue
				var s: Dictionary = MB.surface_arrays(m, i, false, -1)
				var cols: PackedColorArray = s.colors
				var acc := Color(0, 0, 0, 0)
				if cols.size() > 0:
					for c in cols:
						acc += c
					acc /= float(cols.size())
				if shown < 8:
					print("P part=%d tex=%d flags=0x%02X verts=%d tris=%d vcol=(%.2f,%.2f,%.2f,%.2f)" % [
							i, int(p.get("tex_id", -1)), int(p.get("flags", 0)), cols.size(),
							s.indices.size() / 3, acc.r, acc.g, acc.b, acc.a])
					shown += 1
	quit()
