extends SceneTree
const RS = preload("res://re4/Re4Stage.gd")
const TP = preload("res://re4/TplTexture.gd")
const SL = preload("res://re4/StageLoader.gd")

func _initialize() -> void:
	var stage: Dictionary = SL.load_stage("res://../re4data/St1/r100.das")
	var c: Dictionary = RS._common_bins(stage)
	print("common ok=", c.get("ok", false), " keys=", c.keys())
	print("bins=", (c.get("bins", {}) as Dictionary).size())
	var tpls: Array = c.get("tpls", [])
	var ok_n := 0
	for t in tpls:
		if t.get("ok", false):
			ok_n += 1
	print("tpl entries=", tpls.size(), " ok=", ok_n)
	var d: PackedByteArray = c.get("data", PackedByteArray())
	print("data=", d.size())
	var offs: Array = []
	for t in tpls:
		if t.get("ok", false):
			offs.append(int(t["offset"]))
	offs.sort()
	print("tpl offsets: ", offs)
	for i in offs.size():
		var start: int = int(offs[i])
		var stop: int = int(offs[i + 1]) if i + 1 < offs.size() else d.size()
		var texs: Array = TP.palette_textures(d.slice(start, stop))
		print("  tpl ", i, " offset ", start, " байт ", stop - start, " текстур ", texs.size())
	quit(0)
