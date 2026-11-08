extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const Parser := preload("res://re4/RE4BinaryParser.gd")

func _initialize() -> void:
	var f := FileAccess.open("res://../re4data/Evd/r100s03.evd", FileAccess.READ)
	var d := f.get_buffer(f.get_length())
	var r: Dictionary = EI.read_packets(d)
	var bycut := {}
	for pk in r.get("packets", []):
		var id := int(pk["id"])
		if id == 6 or id == 7 or id == 8:
			continue
		var o := int(pk["offset"])
		var nm := Parser._ascii_z(d, o + 0x10, 0x0C)
		if nm == "" or nm.length() < 3:
			nm = "-"
		var c := int(pk["cut"])
		if not bycut.has(c):
			bycut[c] = []
		bycut[c].append("%d:%s" % [id, nm])
	var keys: Array = bycut.keys()
	keys.sort()
	for c in keys:
		print("CUT %-2d  %s" % [c, " ".join(bycut[c])])
	quit()
