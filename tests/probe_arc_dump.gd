extends SceneTree
## Every record of a character/enemy .drs in file order, so the game's index pairs
## (PL_ARC_PTR(arc, N) for the mesh, PL_ARC_PTR(arc, M) for its palette) can be fitted to it.

const P = preload("res://re4/RE4BinaryParser.gd")
const FILES := [
	"/home/user/workspace/re4data/em/pl00.drs",
	"/home/user/workspace/re4data/em/em10.drs",
]


func _initialize() -> void:
	for f in FILES:
		var c: Dictionary = P.open_container(f)
		if not c.get("ok", false):
			print("E %s fail %s" % [f, c.get("error", "")])
			continue
		print("A %s entries=%d" % [f.get_file(), (c["entries"] as Array).size()])
		for e in c.entries:
			print("R %s %d %s %d" % [f.get_file(), int(e.index), String(e.tag), (e.data as PackedByteArray).size()])
	quit()
