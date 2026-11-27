extends SceneTree
## The `Import sound banks` menu entry, end to end: exactly the call `_run_tool("soundbank")`
## makes, on a folder that holds `bio4str.hed` and `bio4bgm.sbb` side by side.

const SND = preload("res://re4/Re4Sound.gd")

const FOLDER := "/tmp/bgm"
const OUT := "/tmp/sbank_out"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var res: Dictionary = SND.import_pair_folder(FOLDER, OUT)
	print("K ok=%s streams=%d seconds=%.2f rate=%d err=%s" % [
		str(res.get("ok", false)), int(res.get("streams", 0)),
		float(res.get("seconds", 0.0)), int(res.get("rate", 0)),
		String(res.get("error", ""))])
	print("K banks=%s" % str(res.get("banks", [])))
	var n := 0
	for f in DirAccess.get_files_at(OUT):
		if f.ends_with(".wav"):
			n += 1
	print("K wav_on_disk=%d" % n)
	quit()
