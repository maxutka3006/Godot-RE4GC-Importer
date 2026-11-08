extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const P = preload("res://re4/RE4BinaryParser.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"

func _initialize() -> void:
	var imp = EI.new()
	var d := FileAccess.get_file_as_bytes(EVD)
	print("F size=%d head=%s" % [d.size(), _hex(d, 0, 0x20)])
	var stream: Dictionary = imp.read_packets(d)
	print("E packets=%d" % stream.packets.size())
	var first: Dictionary = stream.packets[0]
	var last: Dictionary = stream.packets[stream.packets.size() - 1]
	print("E first id=%d off=%d | last id=%d off=%d" % [int(first.id), int(first.offset),
			int(last.id), int(last.offset)])
	quit()

func _hex(d: PackedByteArray, o: int, n: int) -> String:
	var s := ""
	for i in n:
		s += "%02x" % d[o + i]
		if i % 4 == 3:
			s += " "
	return s
