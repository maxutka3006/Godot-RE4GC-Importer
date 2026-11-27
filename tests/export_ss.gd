extends SceneTree
## What the plugin's "RE4: Import GUI textures (ss folder)…" entry runs: EXP.export_dir walks the
## tree, gives every archive its own subfolder and skips the files that carry no TPL. The interface
## set of the debug build is 629 files over three folders, so the walk is the whole point.

const EXP = preload("res://re4/Re4Export.gd")

const SRC := "/home/user/workspace/re4data/ss"
const DST := "/home/user/workspace/frames/ss_export"


func _initialize() -> void:
	var t := Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(DST)
	var r := EXP.export_dir(SRC, DST)
	print("X ok=%s archives=%d tpls=%d images=%d skipped=%d ms=%d" % [
		str(r["ok"]), int(r["archives"]), int(r["tpls"]), int(r["images"]),
		int(r["skipped"]), Time.get_ticks_msec() - t])
	for e in r["errors"]:
		print("X skip ", e)
	var pngs := 0
	for d in ["Item", "Cmn", "Eng"]:
		var n := 0
		for sub in DirAccess.get_directories_at(DST.path_join(d)):
			pngs += DirAccess.get_files_at(DST.path_join(d).path_join(sub)).size()
			n += 1
		print("X %s dirs=%d" % [d, n])
	print("X png_on_disk=%d" % pngs)
	var one: String = DST.path_join("Item").path_join("idm0db")
	print("X sample=%s files=%d" % [one, DirAccess.get_files_at(one).size()])
	quit()
