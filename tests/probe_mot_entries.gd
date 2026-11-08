extends SceneTree
## Which archives in the extract actually carry MOT entries, and what a room .dat holds.
const P = preload("res://re4/RE4BinaryParser.gd")
const FILES := [
	"/home/user/workspace/re4data/St1/r100_00.dat",
	"/home/user/workspace/re4data/St1/r100.das",
	"/home/user/workspace/re4data/St1/r101.das",
]


func _initialize() -> void:
	for f in FILES:
		var c: Dictionary = P.open_container(f)
		if not c.get("ok", false):
			print("H %s fail %s" % [f.get_file(), c.get("error", "")])
			continue
		var hist := {}
		var mots: Array = []
		for e in c["entries"]:
			var t := String(e.tag)
			hist[t] = int(hist.get(t, 0)) + 1
			if t == "MOT":
				mots.append(e)
		print("H %s entries=%d hist=%s" % [f.get_file(), (c["entries"] as Array).size(), str(hist)])
		for e in mots.slice(0, 12):
			print("H   mot index=%d size=%d" % [int(e.index), (e.data as PackedByteArray).size()])
	quit()
