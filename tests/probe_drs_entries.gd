extends SceneTree
## What a character/enemy .drs actually carries: the tag of every entry and its size, so we can
## see whether motions live inside the archive or come from separate .mot files.
const P = preload("res://re4/RE4BinaryParser.gd")
const FILES := [
	"/home/user/workspace/re4data/em/pl00.drs",
	"/home/user/workspace/re4data/em/em10.drs",
]


func _initialize() -> void:
	for f in FILES:
		var c: Dictionary = P.open_container(f)
		if not c.get("ok", false):
			print("D %s fail %s" % [f.get_file(), c.get("error", "")])
			continue
		var ents: Array = c["entries"]
		print("D %s kind=%s entries=%d" % [f.get_file(), c.get("kind", "?"), ents.size()])
		for e in ents:
			print("D   tag=%s index=%d size=%d" % [e.tag, int(e.index), (e.data as PackedByteArray).size()])
	quit()
