extends SceneTree
## What core.das actually holds: the tag list and the size of each entry.
const P = preload("res://re4/RE4BinaryParser.gd")
const PATH := "/home/user/workspace/uploads/core.das_retail"

func _initialize() -> void:
	var c: Dictionary = P.open_container(PATH)
	print("C ok=%s kind=%s entries=%d" % [c.get("ok", false), c.get("kind", ""), (c.get("entries", []) as Array).size()])
	var by_tag := {}
	for e in c.get("entries", []):
		var t := str(e.get("tag", ""))
		var n := int(e.get("size", 0))
		by_tag[t] = by_tag.get(t, 0) + n
	print("C tags=%d" % by_tag.size())
	var keys: Array = by_tag.keys()
	keys.sort()
	for k in keys:
		print("C %s bytes=%d" % [k, by_tag[k]])
	quit()
