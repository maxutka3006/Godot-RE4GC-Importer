extends SceneTree
## The whole folder through the entry the menu calls: every `.hed` table, paired with the bank
## that holds all of its ARAM addresses. Two streams are enough to prove the pairing.
const SND = preload("res://re4/Re4Sound.gd")


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var r: Dictionary = SND.import_pair_folder("/home/user/workspace/re4data_snd", "/tmp/bgm_all", 2)
	print("F ok=%s streams=%d seconds=%.2f size=%d ms=%d" % [
		str(r["ok"]), int(r["streams"]), float(r["seconds"]), int(r["size"]),
		Time.get_ticks_msec() - t0])
	print("F banks=", r["banks"])
	print("F files=", r["files"])
	if not bool(r["ok"]):
		print("F error=", r["error"])
	quit()
