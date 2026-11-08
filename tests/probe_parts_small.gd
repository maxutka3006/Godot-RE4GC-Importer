extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"
const WANT := [89, 80, 26, 36]

static func parts_of(res: Dictionary) -> Array:
	for k in res.keys():
		var v = res[k]
		if v is Array and v.size() > 0 and v[0] is Dictionary and (v[0] as Dictionary).has("tex_id"):
			return v
	return []

static func body_of(holder: Dictionary, hit: Dictionary) -> PackedByteArray:
	if hit.has("data"):
		return hit["data"] as PackedByteArray
	var all: PackedByteArray = holder.get("data", PackedByteArray())
	var off: int = int(hit.get("offset", 0))
	var sz: int = int(hit.get("size", 0))
	if off >= 0 and sz > 0 and off + sz <= all.size():
		return all.slice(off, off + sz)
	return PackedByteArray()

func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var common: Dictionary = RS._common_bins(st)
	var cb: Dictionary = common.get("bins", {})
	print("COMMON ok=%s bins=%d" % [str(common.get("ok", false)), cb.size()])
	if cb.size() > 0:
		var first: Dictionary = cb.values()[0]
		print("KEYS common=%s" % str(first.keys()))
	for block in st.get("blocks", []):
		if int(block.get("block", -1)) != 1:
			continue
		var bins := {}
		for b in block.get("bins", []):
			if b.get("ok", false):
				bins[int(b["id"])] = b
		for w in block["smd"]["works"]:
			var ix: int = int(w["index"])
			if not (ix in WANT):
				continue
			var from_common: bool = bool(w.get("common_bin", false))
			var bin_id: int = int(w["bin"])
			var holder: Dictionary = common if from_common else {"bins": bins}
			var hit: Dictionary = (holder.get("bins", {}) as Dictionary).get(bin_id, {})
			if hit.is_empty():
				print("P w%03d NO BIN %d common=%s" % [ix, bin_id, str(from_common)])
				continue
			var body: PackedByteArray = body_of(holder, hit)
			if body.is_empty():
				print("P w%03d EMPTY BODY bin=%d common=%s" % [ix, bin_id, str(from_common)])
				continue
			var res: Dictionary = MB.parse(body)
			var ps: Array = parts_of(res)
			print("P w%03d bin=%d tpl=%d fl=0x%02x common=%s ok=%s parts=%d" % [
				ix, bin_id, int(w["tpl"]), int(w.get("flags", 0)), str(from_common),
				str(res.get("ok", false)), ps.size()])
			for k in ps.size():
				var p: Dictionary = ps[k]
				print("   part%d flags=0x%02x tex=%d alpha=%d aref=%d ntri=%d" % [
					k, int(p.get("flags", 0)), int(p.get("tex_id", -1)),
					int(p.get("alpha_tex", -1)), int(p.get("alpha_ref", 0)),
					int(p.get("triangles", 0))])
	print("DONE")
