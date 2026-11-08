extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
func _init() -> void:
	var ei = EI.new()
	var rm: Dictionary = ei.read_models("/home/user/workspace/re4data/Evd/r100s03.evd")
	print("models=", rm.get("models", []).size())
	for m in rm.get("models", []):
		print("%s bin=%s tpl=%s mot=%s pos=%s rot=%s parts=%d" % [m.name, m.bin, m.tpl, m.mot, str(m.pos), str(m.rot), (m.parts as Array).size()])
		for p in m.parts:
			print("   + %s bin=%s tpl=%s" % [p.name, p.bin, p.tpl])
	quit()
