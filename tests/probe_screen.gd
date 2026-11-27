extends SceneTree
## What `ss/*/*.snd` holds: the record table, the coefficient set of every record by its own
## index, the decoded length, the share of samples at full scale, and the folder import that
## the menu runs.

const SC = preload("res://re4/Re4Screen.gd")
const ADPCM = preload("res://re4/Re4Adpcm.gd")
const SS := "/home/user/workspace/re4data/ss"
const OUT := "/home/user/workspace/frames/ui"


func _initialize() -> void:
	for path in [SS + "/Cmn/title.snd", SS + "/Eng/title.snd"]:
		var d: PackedByteArray = FileAccess.get_file_as_bytes(path)
		var b: Dictionary = SC.read_bank(d)
		print("S %s size=%d ok=%s stream=%s coefs=%s n=%d err=%s" % [
			path.get_base_dir().get_file(), d.size(), str(b["ok"]),
			"%x" % int(b["stream"]), "%x" % int(b["coefs"]), b["records"].size(),
			String(b["error"])])
		if not bool(b["ok"]):
			continue
		var total := 0
		var worst := 0.0
		for i in b["records"].size():
			var r: Dictionary = b["records"][i]
			var co: Array = SC.coef_set(d, int(b["coefs"]), int(r["index"]))
			@warning_ignore("integer_division")
			var start: int = int(b["stream"]) + int(r["nibbles"]) / 2
			var pcm: Array = ADPCM.decode(d, start, int(r["samples"]), co)
			var over := 0
			for v in pcm:
				if absi(int(v)) >= 32767:
					over += 1
			var clip := 100.0 * float(over) / float(maxi(1, pcm.size()))
			worst = maxf(worst, clip)
			total += pcm.size()
			print("  S#%d rate=%d cnt=%d idx=%d dur=%.2f clip=%.2f%%" % [i, int(r["rate"]),
				int(r["samples"]), int(r["index"]),
				float(pcm.size()) / float(r["rate"]), clip])
		print("  S total %.2f s worst_clip=%.2f%%" % [float(total) / 32000.0, worst])
	var res: Dictionary = SC.import_folder(SS, OUT)
	print("I ok=%s banks=%d streams=%d seconds=%.2f files=%d err=%s" % [
		str(res["ok"]), res["banks"], res["streams"], float(res["seconds"]),
		res["files"].size(), String(res["error"])])
	quit()
