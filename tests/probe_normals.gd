extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const P = preload("res://re4/RE4BinaryParser.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var nbins := 0
	var verts := 0
	var zero := 0
	var zero_bins := 0
	for block in st.get("blocks", []):
		var raw: PackedByteArray = FileAccess.get_file_as_bytes(str(block["path"]))
		var body: Dictionary = P.parse_container(raw, str(block["path"]))
		var bdata: PackedByteArray = raw
		if body.get("ok", false):
			for it in body["entries"]:
				if str(it["tag"]) == "SMD":
					bdata = it["data"]
					break
		for b in block.get("bins", []):
			if not b.get("ok", false):
				continue
			var o: int = int(b["offset"])
			var sz: int = int(b["size"])
			var m: Dictionary = MB.parse(bdata.slice(o, o + sz))
			if not m.get("ok", false):
				continue
			nbins += 1
			var nrm: PackedInt32Array = m["nrm"]
			var z := 0
			var t := 0
			@warning_ignore("integer_division")
			for i in range(nrm.size() / 4):
				t += 1
				if nrm[i * 4] == 0 and nrm[i * 4 + 1] == 0 and nrm[i * 4 + 2] == 0:
					z += 1
			verts += t
			zero += z
			if t > 0 and z == t:
				zero_bins += 1
	print("NRM bins=%d normals=%d zero=%d zero_bins=%d zero_pct=%.1f" % [nbins, verts, zero, zero_bins,
			(100.0 * float(zero) / float(maxi(verts, 1)))])
	quit()
