extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
func _initialize() -> void:
	print("UNIT %s" % str(SL.MM_PER_METER))
	var st: Dictionary = SL.load_stage("res://../re4data/St1/r100.das", {})
	var k := 0
	for blk in st.get("blocks", []):
		for w in blk["smd"]["works"]:
			if int(w["work_no"]) == SL.WORK_NO_UNUSED:
				continue
			var p: Vector3 = w["pos"]
			if p.length() < 1.0:
				continue
			var t: Transform3D = SL.record_transform(w, SL.MM_PER_METER, false)
			print("TF idx=%d pos=(%.1f,%.1f,%.1f) origin=(%.2f,%.2f,%.2f) ang=(%.3f,%.3f,%.3f)" % [
					int(w["index"]), p.x, p.y, p.z, t.origin.x, t.origin.y, t.origin.z,
					w["ang"].x, w["ang"].y, w["ang"].z])
			k += 1
			if k >= 4:
				quit()
				return
	quit()
