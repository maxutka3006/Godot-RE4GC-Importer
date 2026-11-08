extends SceneTree
## The three new Project -> Tools entries, run without the editor: sound -> wav, interface
## palettes -> png, message font -> BMFont.
const SND := preload("res://re4/Re4Sound.gd")
const EXP := preload("res://re4/Re4Export.gd")


func _initialize() -> void:
	var t := Time.get_ticks_msec()
	var s: Dictionary = SND.import_file("/home/user/workspace/uploads/bio4evt_002.capdsp",
		"/home/user/workspace/out/snd")
	print("T sound ok=%s kind=%s streams=%d sec=%.2f rate=%d err=%s nfiles=%d ms=%d" % [
		str(s["ok"]), str(s["kind"]), int(s["streams"]), float(s["seconds"]), int(s["rate"]),
		str(s["error"]), (s["files"] as Array).size(), Time.get_ticks_msec() - t])

	t = Time.get_ticks_msec()
	var x: Dictionary = EXP.export_tpls("/home/user/workspace/re4data/etc/core.das",
		"/home/user/workspace/out/hud", "core")
	print("T hud ok=%s entries=%d tpls=%d images=%d skipped=%d err=%s ms=%d" % [
		str(x["ok"]), int(x["entries"]), int(x["tpls"]), int(x["images"]), int(x["skipped"]),
		str(x["error"]), Time.get_ticks_msec() - t])

	t = Time.get_ticks_msec()
	var y: Dictionary = EXP.export_tpls("/home/user/workspace/ss/ss/Eng/title.dat",
		"/home/user/workspace/out/title", "title")
	print("T title ok=%s entries=%d tpls=%d images=%d skipped=%d err=%s ms=%d" % [
		str(y["ok"]), int(y["entries"]), int(y["tpls"]), int(y["images"]), int(y["skipped"]),
		str(y["error"]), Time.get_ticks_msec() - t])

	t = Time.get_ticks_msec()
	for f in ["common_p", "sscrn_p", "system_j", "stage1_j"]:
		var z: Dictionary = EXP.export_font("/home/user/workspace/font/font/%s.fnt" % f,
			"/home/user/workspace/out/font")
		print("T font %s ok=%s glyphs=%d atlas=%s adv=%s err=%s" % [f, str(z["ok"]),
			int(z["glyphs"]), str(z["atlas"]), str(z["advance"]), str(z["error"])])
	print("T done ms=%d" % (Time.get_ticks_msec() - t))
	quit()
