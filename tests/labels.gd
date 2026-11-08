extends SceneTree
const Parser = preload("res://re4/RE4BinaryParser.gd")

func _initialize() -> void:
	var d := FileAccess.get_file_as_bytes("res://../re4data/Evd/r100s03.evd")
	var ev: Dictionary = Parser.parse_event(d)
	var n := 0
	for it in ev.items:
		var lbl := String(it.label)
		if lbl.contains("face") or lbl.ends_with(".bin") or lbl.contains("model/"):
			print(lbl, "  ", (it.data as PackedByteArray).size())
		n += 1
	print("total ", n)
