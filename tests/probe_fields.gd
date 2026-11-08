extends SceneTree
## The Scroll Tool prints ID (obj->type), LIT_MASK (LightInfo.SelectMask), OT (ot_type) and COL
## (cullShort[CullMode]). This dumps what the importer actually parses per work, so the columns can
## be compared one to one instead of guessed.
const SL = preload("res://re4/StageLoader.gd")

func _initialize() -> void:
	var st: Dictionary = SL.load_stage("res://../re4data/St1/r100.das")
	print("STAGE ok=%s blocks=%d" % [str(st.get("ok", false)), (st.get("blocks", []) as Array).size()])
	var blocks: Array = st.get("blocks", [])
	for b in blocks:
		var works: Array = (b.get("smd", {}) as Dictionary).get("works", [])
		print("B%d works=%d" % [int(b.get("block", -1)), works.size()])
		if works.size() > 0 and int(b.get("block", -1)) == 1:
			print("KEYS %s" % str((works[0] as Dictionary).keys()))
	for b in blocks:
		if int(b.get("block", -1)) != 1:
			continue
		var works: Array = (b.get("smd", {}) as Dictionary).get("works", [])
		for i in [85, 88, 89, 90, 93]:
			if i < works.size():
				var w: Dictionary = works[i]
				print("W%03d %s" % [i, str(w)])
	quit()
