extends SceneTree
## The first bytes of every kind of entry in a model archive, so a sound bank can be told from
## a motion table without guessing by the tag name.
const P = preload("res://re4/RE4BinaryParser.gd")


func _initialize() -> void:
	var p := "/home/user/workspace/re4data/em/pl00.drs"
	var c: Dictionary = P.open_container(p)
	var seen := {}
	for e in c.get("entries", []):
		var t := String(e.get("tag", "?"))
		if t == "" or seen.get(t, 0) >= 2:
			continue
		seen[t] = int(seen.get(t, 0)) + 1
		var d: PackedByteArray = e.get("data", PackedByteArray())
		var hex := ""
		for i in min(32, d.size()):
			hex += "%02x" % d[i]
		print("X %s size=%d off=%d %s" % [t, int(e.get("size", 0)), int(e.get("offset", 0)), hex])
	quit()
