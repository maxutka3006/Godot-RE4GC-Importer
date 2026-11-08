extends SceneTree
## Entry order of a .drs: the game takes a model as PL_ARC_PTR(arc, N) and its palette as
## PL_ARC_PTR(arc, M), so the raw index of every record is what pairs them.

const P = preload("res://re4/RE4BinaryParser.gd")
const FILES := [
	"/home/user/workspace/re4data/em/pl00.drs",
	"/home/user/workspace/re4data/em/em10.drs",
]


func _initialize() -> void:
	for f in FILES:
		var c: Dictionary = P.open_container(f)
		if not c.get("ok", false):
			print("E %s fail %s" % [String(f).get_file(), c.get("error", "")])
			continue
		var ents: Array = c["entries"]
		print("E %s entries=%d" % [String(f).get_file(), ents.size()])
		for i in mini(20, ents.size()):
			var e: Dictionary = ents[i]
			print("E   i=%d tag=%s size=%d" % [int(e["index"]), String(e["tag"]), (e["data"] as PackedByteArray).size()])
	quit()
