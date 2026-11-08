extends SceneTree
## Prints every entry of a room archive with its offset and size, so the SMX region can be read
## directly instead of being computed by subtracting sizes (entries are aligned, not packed).

const P = preload("res://re4/RE4BinaryParser.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	var das: Dictionary = P.open_container(PATH)
	for it in das.get("entries", []):
		print("A %2d %-4s off=%-8d size=%-8d" % [int(it.get("index", 0)),
				str(it.get("tag", "")), int(it.get("offset", 0)), int(it.get("size", 0))])
	quit()
