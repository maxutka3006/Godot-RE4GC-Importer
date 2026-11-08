extends SceneTree
## Which palette each room record actually gets, and how big it is: an untextured surface is a
## palette that came out empty or too short, and the ids tell whether it is the common SMD table
## or a per-block one.

const SL = preload("res://re4/StageLoader.gd")

const DAS := "res://../re4data/St1/r100.das"


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(DAS, {})
	print("STAGE room=%s blocks=%d" % [st.get("room", ""), (st.get("blocks", []) as Array).size()])
	for b in st.get("blocks", []):
		var smd: Dictionary = b["smd"]
		var n_tpl: int = int(smd.get("n_tpl", 0))
		var good := 0
		var sizes := []
		for t in b.get("tpls", []):
			if t.get("ok", false):
				good += 1
				sizes.append(int(t.get("count", -1)))
		print("BLOCK %02d %s records=%d n_tpl=%d tpl_parsed=%d sizes=%s" % [
			int(b["block"]), str(b["path"]).get_file(), (smd["works"] as Array).size(),
			n_tpl, good, str(sizes)])
		# which tpl ids the records ask for, and whether they came from the common table
		var want := {}
		for w in smd["works"]:
			if int(w["work_no"]) == SL.WORK_NO_UNUSED:
				continue
			var k := "%s:%d" % ["common" if bool(w.get("common_bin", false)) else "block", int(w["tpl"])]
			want[k] = int(want.get(k, 0)) + 1
		print("  want %s" % str(want))
	quit()
