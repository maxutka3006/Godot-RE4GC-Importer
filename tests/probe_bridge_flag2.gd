extends SceneTree
## The SMX records live under stage.smx.works keyed by WorkNo (85 of them), and the block works
## under block.smd.works. Print the keys of one parsed work, then every work that carries one of
## the five surviving bridge numbers together with its SMX record and its own flag bytes.

const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const WANT := [6, 40, 90, 91, 92]


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH, {"blocks": true})
	var smx: Dictionary = (st.get("smx", {}) as Dictionary).get("works", {})
	var ks: Array = smx.keys()
	print("G smx n=%d min=%s max=%s" % [ks.size(), str(ks.min()), str(ks.max())])
	var blocks: Array = st.get("blocks", [])
	print("G blocks=%d b0keys=%s" % [blocks.size(), str((blocks[0] as Dictionary).keys())])
	for i in range(blocks.size()):
		var b: Dictionary = blocks[i]
		var smd: Dictionary = b.get("smd", {})
		var ws: Array = smd.get("works", [])
		if ws.is_empty():
			continue
		if i == 0:
			print("G workkeys=%s" % str((ws[0] as Dictionary).keys()))
			print("G work0=%s" % str(ws[0]))
		for rec in ws:
			var wn: int = int((rec as Dictionary).get("work_no", -1))
			if not WANT.has(wn):
				continue
			var sw: Dictionary = smx.get(wn, {})
			print("G b=%d work_no=%d flag=%s gc=%s r=%.1f smx=%s" % [
				i, wn, str(rec.get("flag", "?")), str(rec.get("gc_flag", "?")),
				float(rec.get("radius", 0.0)), "none" if sw.is_empty() else str(sw.get("flag"))])
	print("G done")
	quit()
