extends SceneTree
## What a model archive carries: the tag histogram and every entry, so a sound bank inside
## pl00.drs can be told apart from a texture or an animation table.
const P = preload("res://re4/RE4BinaryParser.gd")


func _collect(c, out: Dictionary) -> void:
	for e in c.get("entries", []):
		var t := String(e.get("tag", "?"))
		out[t] = int(out.get(t, 0)) + 1
		if e.has("entries"):
			_collect(e, out)


func _initialize() -> void:
	for p in ["/home/user/workspace/re4data/em/pl00.drs", "/home/user/workspace/re4data/em/em10.drs"]:
		var c: Dictionary = P.open_container(p)
		var tags := {}
		_collect(c, tags)
		var keys := tags.keys()
		keys.sort()
		var line: Array = []
		for k in keys:
			line.append("%s=%d" % [k, tags[k]])
		print("D %s ok=%s entries=%d tags={%s}" % [p.get_file(), str(c.get("ok", false)),
			int(c.get("entries", []).size()), " ".join(line)])
		for e in c.get("entries", []):
			print("D   %s tag=%s size=%d" % [String(e.get("name", "?")), String(e.get("tag", "?")),
				int(e.get("size", 0))])
	quit()
