extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"

func _initialize() -> void:
	var imp = EI.new()
	print("C SET_OM=%d SET_POS=%d SET_MOT=%d SET_PARTS=%d" % [EI.SET_OM, EI.SET_POS,
			EI.SET_MOT, EI.SET_PARTS])
	var d := FileAccess.get_file_as_bytes(EVD)
	var stream: Dictionary = imp.read_packets(d)
	var hist := {}
	for pk in stream.packets:
		var id := int(pk.id)
		hist[id] = hist.get(id, 0) + 1
	var keys := hist.keys()
	keys.sort()
	for k in keys:
		print("P id=%d x%d" % [k, hist[k]])
	var mdl: Dictionary = imp.read_models(EVD)
	for m in mdl.models:
		print("M %s pos=%s rot=%s attach=%d oya=%s mots=%d" % [m.name, m.pos, m.rot,
				int(m.attach_part), String(m.get("oya", "")), (m.mots as Array).size()])
	quit()
