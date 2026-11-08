extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"
const WANT := [89, 80, 4]

static func surf_of(res: Dictionary) -> Array:
	for k in res.keys():
		var v = res[k]
		if v is Array and v.size() > 0 and v[0] is Dictionary and (v[0] as Dictionary).has("tex_id"):
			return v
	return []

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var common: Dictionary = RS._common_bins(st)
	for block in st.get("blocks", []):
		if int(block.get("block", -1)) != 1:
			continue
		for w in block["smd"]["works"]:
			var ix: int = int(w["index"])
			if not (ix in WANT):
				continue
			var hit: Dictionary = (common.get("bins", {}) as Dictionary).get(int(w["bin"]), {})
			if hit.is_empty():
				print("UV w%03d no bin" % ix)
				continue
			var all: PackedByteArray = common.get("data", PackedByteArray())
			var body: PackedByteArray = all.slice(int(hit["offset"]), int(hit["offset"]) + int(hit["size"]))
			var res: Dictionary = MB.parse(body)
			var ss: Array = surf_of(res)
			for k in ss.size():
				var s: Dictionary = ss[k]
				var uvs: PackedVector2Array = s.get("uvs", PackedVector2Array())
				if uvs.size() == 0:
					print("UV w%03d s%d tex=%d no uvs" % [ix, k, int(s.get("tex_id", -1))])
					continue
				var mn := Vector2(1e9, 1e9)
				var mx := Vector2(-1e9, -1e9)
				for uv in uvs:
					mn.x = minf(mn.x, uv.x); mn.y = minf(mn.y, uv.y)
					mx.x = maxf(mx.x, uv.x); mx.y = maxf(mx.y, uv.y)
				print("UV w%03d s%d tex=%d uv=(%.2f..%.2f, %.2f..%.2f) n=%d" % [
					ix, k, int(s.get("tex_id", -1)), mn.x, mx.x, mn.y, mx.y, uvs.size()])
	print("SUM done")
