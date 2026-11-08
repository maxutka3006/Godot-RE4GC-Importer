extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const DAS = "/home/user/workspace/re4data/St1/r100.das"
const BLACK := [80, 81, 82, 83, 84, 85, 86, 89, 26, 41, 58, 59, 93, 94, 95, 36, 37, 63, 18, 44, 48, 4, 87, 88]

func _initialize() -> void:
	var stage: Dictionary = SL.load_stage(DAS, {})
	var common: Dictionary = RS._common_bins(stage)
	var bins: Dictionary = common.get("bins", {})
	print("BIN common=%d" % bins.size())
	for block in stage.get("blocks", []):
		for w in (block.get("smd", {}) as Dictionary).get("works", []):
			var idx: int = int(w["index"])
			if not BLACK.has(idx):
				continue
			var holder: Dictionary = common if bool(w.get("common_bin", false)) else {"bins": (block.get("bins", {}) as Dictionary)}
			var hit: Dictionary = (holder.get("bins", {}) as Dictionary).get(int(w["bin"]), {})
			if hit.is_empty():
				print("P w%03d no bin %d" % [idx, int(w["bin"])])
				continue
			var bytes: PackedByteArray = hit.get("data", PackedByteArray())
			if bytes.is_empty():
				print("P w%03d bin %d keys=%s" % [idx, int(w["bin"]), str(hit.keys())])
				continue
			var m: Dictionary = MB.parse(bytes)
			if not m.get("ok", false):
				print("P w%03d parse %s" % [idx, m.get("error", "")])
				continue
			var line := "P w%03d bin=%d tpl=%d n_tex=%d" % [idx, int(w["bin"]), int(w["tpl"]), int(m.get("n_tex", -1))]
			for pp in m.get("parts", []):
				line += " [f=%02x t=%d a=%d r=%d]" % [int(pp.get("flags", 0)), int(pp.get("tex_id", -1)),
						int(pp.get("alpha_tex", -1)), int(pp.get("alpha_ref", -1))]
			print(line)
	quit()
