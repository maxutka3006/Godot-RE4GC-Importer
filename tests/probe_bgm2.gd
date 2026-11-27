extends SceneTree
## bio4str.hed and its two tables against the bank it indexes: the stream count, the ARAM address
## of every stream, and a short decode, so the index path is checked on the real disc files.
const SND = preload("res://re4/Re4Sound.gd")

const DIR := "/home/user/workspace/re4data_snd/"
const HED := DIR + "bio4str.hed"
const SBB := DIR + "bio4bgm.sbb"


func _initialize() -> void:
	var h: PackedByteArray = FileAccess.get_file_as_bytes(HED)
	var bank: PackedByteArray = FileAccess.get_file_as_bytes(SBB)
	print("T hed=%d bank=%d" % [h.size(), bank.size()])
	for ti in 2:
		var t0 := Time.get_ticks_msec()
		var tab: Dictionary = SND.stream_table(h, ti)
		var st: Array = tab.get("streams", [])
		var sec := 0.0
		var fits := 0
		for s in st:
			sec += float(s["seconds"])
			if int(s["aram"]) + int(s["size"]) <= bank.size():
				fits += 1
		print("T table=%d ok=%s at=0x%x count=%d streams=%d fits=%d total=%.1fs ms=%d" % [
			ti, str(tab.get("ok", false)), int(tab.get("table_at", 0)), int(tab.get("count", 0)),
			st.size(), fits, sec, Time.get_ticks_msec() - t0])
		for i in range(min(3, st.size())):
			var s: Dictionary = st[i]
			print("  #%d hdr@0x%x aram=0x%x size=%d rate=%d %.2fs" % [
				i, int(s["header_at"]), int(s["aram"]), int(s["size"]), int(s["rate"]),
				float(s["seconds"])])
	var r: Dictionary = SND.import_pair(HED, SBB, "/home/user/workspace/frames/bgm", 0, 3)
	print("I ok=%s streams=%d seconds=%.2f size=%d err=%s" % [
		str(r["ok"]), int(r["streams"]), float(r["seconds"]), int(r["size"]), String(r["error"])])
	print("I files=", r["files"])
	quit()
