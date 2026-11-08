extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")

func _initialize() -> void:
	var path := "/home/user/workspace/re4data/St1/r100.das"
	if not FileAccess.file_exists(path):
		path = "/home/user/workspace/uploads/r100.das"
	var d: Dictionary = P.open_container(path)
	print("N ok=%s entries=%d" % [d.get("ok", false), d.get("entries", []).size()])
	var seen := {}
	for e in d.get("entries", []):
		var t := str(e.get("tag", "?"))
		seen[t] = seen.get(t, 0) + 1
		print("T %-6s size=%d" % [t, int(e.get("size", 0))])
	print("SEEN %s" % str(seen))
	quit()
