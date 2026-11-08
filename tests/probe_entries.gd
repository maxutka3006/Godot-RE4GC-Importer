extends SceneTree
## Every entry of a room archive, and for each SMD entry its cSmd header and work count.
## game.cpp:378-380 takes SMD 0 as the room and SMD 1 as the common SMD (pSmdComn), so the
## count of SMD entries decides whether records flagged 0x10 have a source at all.
const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const FILES := ["/home/user/workspace/re4data/St1/r101.das",
		"/home/user/workspace/re4data/St1/r100.das"]


func _initialize() -> void:
	for path in FILES:
		var c: Dictionary = P.open_container(path)
		print("E == %s ok=%s entries=%d" % [path.get_file(), str(c.get("ok", false)),
				(c.get("entries", []) as Array).size()])
		var smd_no := 0
		for e in c.get("entries", []):
			var tag := String(e["tag"])
			var data: PackedByteArray = e["data"]
			var extra := ""
			if tag == "SMD":
				var smd: Dictionary = SL.parse_csmd(data)
				extra = "  SMD#%d ver=%d flag=0x%02x n_model=%d works=%d bins=%d tpls=%d ok=%s" % [
						smd_no, int(smd.get("version", -1)), int(smd.get("flag", -1)),
						int(smd.get("n_model", -1)), (smd.get("works", []) as Array).size(),
						int(smd.get("n_bin", -1)), int(smd.get("n_tpl", -1)), str(smd.get("ok", false))]
				smd_no += 1
			print("E  %2d %-5s %8d%s" % [int(e["index"]), tag, data.size(), extra])
	quit(0)
