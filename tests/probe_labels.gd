extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")
func _init() -> void:
	for f in ["/home/user/workspace/re4data/em/pl00.drs", "/home/user/workspace/re4data/em/em10.drs"]:
		var c: Dictionary = P.open_container(f)
		print(f.get_file(), " entries=", (c.get("entries", []) as Array).size())
		var i := 0
		for it in c.get("entries", []):
			i += 1
			if i <= 25:
				print("   ", it.get("label"), " tag=", it.get("tag"), " ", (it.get("data", PackedByteArray()) as PackedByteArray).size())
	quit()
