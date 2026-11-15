extends SceneTree
## What the room's own SMX says about cull in r120. Event models never receive it - Re4Character
## builds their materials with a hardcoded CULL_BACK - so the question is whether there is anything
## to receive at all, i.e. whether any work of this room culls front faces or none.

const SL = preload("res://re4/StageLoader.gd")

const DAS := "/home/user/workspace/re4data/St1/r120.das"


func _initialize() -> void:
	_go()


func _go() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	var smx: Dictionary = st.get("smx", {})
	var works: Dictionary = smx.get("works", {})
	print("S ok=%s n=%d keys=%d" % [str(st.get("ok", false)), int(smx.get("n", 0)), works.size()])
	var hist := {}
	var rows: Array = []
	for k in works.keys():
		var w: Dictionary = works[k]
		var c: int = int(w.get("cull", -1))
		hist[c] = int(hist.get(c, 0)) + 1
		rows.append({"no": int(k), "cull": c, "ot": int(w.get("ot_type", 0)),
				"flag": int(w.get("flag", 0))})
	print("S cull histogram %s" % str(hist))
	rows.sort_custom(func(a, b): return a["no"] < b["no"])
	var shown := 0
	for r in rows:
		if shown >= 20:
			break
		print("S work=%d cull=%d ot=%d flag=%d" % [r["no"], r["cull"], r["ot"], r["flag"]])
		shown += 1
	quit()
