extends SceneTree
## Groups live behind flag bit0 in the cSmd header: without the flag the file has no group
## table at all and the editor's GroupType dictionary has nothing to name. This walks r101 and
## every block of r100 to see which rooms actually carry groups.

const SL = preload("res://re4/StageLoader.gd")
const P = preload("res://re4/RE4BinaryParser.gd")

const BASE := "/home/user/workspace/re4data/St1/"


func _initialize() -> void:
	var files: Array = [BASE + "r101.das"]
	for i in 5:
		files.append(BASE + "r100_%02d.dat" % i)
	for path in files:
		var das: Dictionary = P.open_container(str(path))
		if not das.get("ok", false):
			print("G fail %s %s" % [str(path).get_file(), str(das.get("error", ""))])
			continue
		var smd := PackedByteArray()
		var tags: Array = []
		for it in das.get("entries", []):
			tags.append(str(it.get("tag", "")))
			if str(it.get("tag", "")) == "SMD" and int(it.get("size", 0)) > 0x40:
				smd = it["data"]
		if smd.is_empty():
			print("G no_smd %s tags=%s" % [str(path).get_file(), ",".join(tags)])
			continue
		var c: Dictionary = SL.parse_csmd(smd)
		var works: Array = c.get("works", [])
		var groups: Array = c.get("groups", [])
		print("G %s flag=0x%02X n_model=%d works=%d groups=%d" % [
			str(path).get_file(), int(c.get("flag", 0)), int(c.get("n_model", 0)),
			works.size(), groups.size()])
		for g in groups.slice(0, 12):
			print("G   group %s" % str(g))
		# which works resolve to no mesh at all is what "does not import" means in practice
		var no_bin := 0
		var no_tpl := 0
		for w in works:
			if int(w.get("bin", 255)) == 255:
				no_bin += 1
			if int(w.get("tpl", 255)) == 255:
				no_tpl += 1
		print("G   bin255=%d tpl255=%d" % [no_bin, no_tpl])
	quit()
