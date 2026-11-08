extends SceneTree
## What tags a character archive actually holds: the model import looks for motions by tag, and
## tools/arc_names.py in the game repo maps the container's "FCV" tag to the name MOT (a motion).
const P = preload("res://re4/RE4BinaryParser.gd")


func _initialize() -> void:
	for p in ["/home/user/workspace/re4data/em/em10.drs", "/home/user/workspace/re4data/em/pl00.drs"]:
		var c: Dictionary = P.open_container(p)
		var hist := {}
		var first := {}
		for e in c.get("entries", []):
			var t := String(e.tag)
			hist[t] = int(hist.get(t, 0)) + 1
			if not first.has(t):
				first[t] = "%d:%d" % [int(e.index), (e.data as PackedByteArray).size()]
		print("G %s ok=%s entries=%d" % [p.get_file(), c.get("ok", false), c.get("entries", []).size()])
		print("G   tags=%s" % [hist])
		print("G   first=%s" % [first])
	quit()
