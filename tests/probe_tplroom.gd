extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const TP = preload("res://re4/TplTexture.gd")
const P = preload("res://re4/RE4BinaryParser.gd")

func _initialize() -> void:
	var stage: Dictionary = SL.load_stage("res://../re4data/St1/r100.das")
	var ids := {}
	for b in stage.get("blocks", []):
		var tpls: Array = b.get("tpls", [])
		var ok_n := 0
		for t in tpls:
			if t.get("ok", false):
				ok_n += 1
		print("block %d: tpl entries %d, ok %d, offsets %s" % [int(b["block"]), tpls.size(), ok_n,
			str(tpls.map(func(t): return int(t["offset"])))])
		for w in b["smd"]["works"]:
			ids[int(w["tpl"])] = int(ids.get(int(w["tpl"]), 0)) + 1
	print("tpl ids у записей: ", ids)
	# сколько текстур даёт палитра первого блока
	var b0: Dictionary = stage["blocks"][0]
	var f := FileAccess.open(str(b0["path"]), FileAccess.READ)
	var d: PackedByteArray = f.get_buffer(f.get_length())
	f.close()
	var offs: Array = []
	for t in b0.get("tpls", []):
		if t.get("ok", false):
			offs.append(int(t["offset"]))
	offs.sort()
	print("offsets блока 0: ", offs)
	for i in offs.size():
		var start: int = int(offs[i])
		var stop: int = int(offs[i + 1]) if i + 1 < offs.size() else d.size()
		var texs: Array = TP.palette_textures(d.slice(start, stop))
		print("  tpl ", i, " байт ", stop - start, " текстур ", texs.size())
	quit(0)
