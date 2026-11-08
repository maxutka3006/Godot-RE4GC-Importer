extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const MB = preload("res://re4/MeshBuilder.gd")

func _initialize() -> void:
	var st: Dictionary = SL.load_stage("res://../re4data/St1/r100.das", {"dir": "/home/user/workspace/re4data/St1"})
	print("stage ok=", st.get("ok", false), " err=", st.get("error", ""))
	var dumped := false
	var all := {}
	for block in st.get("blocks", []):
		var hist := {}
		var ok := 0
		for b in block.get("bins", []):
			if not b.get("ok", false):
				continue
			if not dumped:
				dumped = true
				print("keys бин: ", b.keys())
				for kk in b.keys():
					var v = b[kk]
					if v is Dictionary:
						print("  dict ", kk, " -> ", v.keys())
					elif v is Array:
						print("  array ", kk, " len ", v.size(), " first ", (v[0].keys() if v.size() > 0 and v[0] is Dictionary else ""))
			var parts = b.get("parts", [])
			if not (parts is Array):
				continue
			if parts.is_empty():
				continue
			ok += 1
			for p in parts:
				var t: int = int(p.get("tex_id", -1))
				hist[t] = int(hist.get(t, 0)) + 1
				all[t] = int(all.get(t, 0)) + 1
		var keys: Array = hist.keys()
		keys.sort()
		var s := ""
		for k in keys:
			s += "%d:%d " % [k, hist[k]]
		print("block ", block.get("block", "?"), " моделей ", ok, " tex_id ", s)
	var nums: Array = all.keys()
	nums.sort()
	print("всего разных tex_id: ", nums.size(), " диапазон ", nums[0] if nums.size() > 0 else -1, "..", nums[nums.size() - 1] if nums.size() > 0 else -1)

	var tpl: Dictionary = SL.load_stage("res://../re4data/St1/r100.das", {})
	var tpls: Array = tpl.get("room_tpls", [])
	print("TPL в .das: ", tpls.size())
	quit(0)
