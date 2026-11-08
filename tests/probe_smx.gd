extends SceneTree
## Dumps the SMX entry of a room archive. The .das body is compressed in the file, so the bytes
## have to come from the parser, which unpacks it.

const P = preload("res://re4/RE4BinaryParser.gd")

const ROOMS := [["r101", "/home/user/workspace/re4data/St1/r101.das"],
		["r100", "/home/user/workspace/re4data/St1/r100.das"]]


func _initialize() -> void:
	for pair in ROOMS:
		var das: Dictionary = P.open_container(String(pair[1]))
		for it in das.get("entries", []):
			if str(it.get("tag", "")) != "SMX":
				continue
			var data: PackedByteArray = it.get("data", PackedByteArray())
			var out := "/home/user/workspace/smx_%s.bin" % String(pair[0])
			var f := FileAccess.open(out, FileAccess.WRITE)
			f.store_buffer(data)
			f.close()
			print("S %s smx size=%d ver=%d n=%d -> %s" % [String(pair[0]), data.size(),
					int(data[0]) if data.size() > 0 else -1,
					int(data[1]) if data.size() > 1 else -1, out])
			break
	quit()
