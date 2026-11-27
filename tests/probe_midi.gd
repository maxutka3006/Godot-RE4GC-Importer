extends SceneTree
## The sample banks of `bio4midi`: how many banks, how many records, and whether every
## record decodes with the coefficient set its own `adpcmIndex` names.
const MD = preload("res://re4/Re4Midi.gd")
const DIR := "/home/user/workspace/sndin"
const OUT := "/home/user/workspace/frames/midiprobe"

func _initialize() -> void:
	var r: Dictionary = MD.import_folder(DIR, OUT)
	if not bool(r.get("ok", false)):
		print("M no: %s" % String(r.get("error", "")))
		quit()
		return
	print("M banks=%d samples=%d seconds=%.2f rates=%s" % [int(r["banks"]),
		int(r["streams"]), float(r["seconds"]), str(r["rates"])])
	var hed := FileAccess.get_file_as_bytes(DIR + "/bio4midi.hed")
	var dat := FileAccess.get_file_as_bytes(DIR + "/bio4midi.dat")
	var offs: Array = MD.bank_offsets(hed)
	var files: int = 0
	for bi in offs.size():
		var b: Dictionary = MD.block_layout(dat, int(offs[bi]))
		if not bool(b.get("ok", false)):
			print("M bank %d: %s" % [bi, String(b.get("error", ""))])
			continue
		@warning_ignore("integer_division")
		print("M b%02d entries=%d coef_sets=%d" % [bi, int(b["count"]),
			(dat.size() - int(b["coefs"])) / 46])
		files += int(b["count"])
	print("M records=%d files=%d" % [files, (r["files"] as Array).size()])
	quit()
