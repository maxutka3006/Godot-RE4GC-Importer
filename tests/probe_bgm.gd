extends SceneTree
## Every sound file of the bgm folder through the importer's own scanner: how many CAPDSP
## streams each one holds and how long they play, so the fixed search is checked on real data.
const SND = preload("res://re4/Re4Sound.gd")

const DIR := "/home/user/workspace/re4data_snd"
const NAMES := ["bio4str.hed", "bio4midi.hed", "bio4midi.dat", "doorse.hed", "doorse.dat", "bio4bgm.sbb"]


func _initialize() -> void:
	for nm in NAMES:
		var p: String = DIR + "/" + nm
		var d: PackedByteArray = FileAccess.get_file_as_bytes(p)
		if d.is_empty():
			print("B ", nm, " NOT READ")
			continue
		var t0 := Time.get_ticks_msec()
		var r: Dictionary = SND.scan(d)
		var st: Array = r.get("streams", [])
		var total := 0.0
		for s in st:
			total += float(s["seconds"])
		print("B %s size=%d streams=%d total=%.1fs ms=%d" % [nm, d.size(), st.size(), total, Time.get_ticks_msec() - t0])
		for i in range(min(3, st.size())):
			var s: Dictionary = st[i]
			print("  at=0x%x size=%d rate=%d stereo=%s samples=%d %.3fs" % [
				int(s["offset"]), int(s["size"]), int(s["rate"]), str(s["stereo"]),
				int(s["samples"]), float(s["seconds"])])
		if st.size() > 3:
			var last: Dictionary = st[st.size() - 1]
			print("  last at=0x%x %.3fs" % [int(last["offset"]), float(last["seconds"])])
	quit()
