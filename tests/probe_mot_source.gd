extends SceneTree
## Which bin names the event's Mot packets use and whether they resolve: the source a model import
## would have to read its animations from.
const EI = preload("res://re4/EvdImporter.gd")


func _initialize() -> void:
	var imp = EI.new()
	var r: Dictionary = imp.read_models("/home/user/workspace/re4data/Evd/r100s03.evd")
	print("N ok=%s models=%d" % [r.get("ok", false), (r.get("models", []) as Array).size()])
	for m in r.get("models", []):
		var nm := String(m.get("name", "?"))
		var mots: Array = m.get("mots", [])
		print("N model %s mots=%d" % [nm, mots.size()])
		for e in mots.slice(0, 4):
			print("N   cut=%d bin=%s frame=%d" % [int(e.get("cut", -1)), String(e.get("bin", "")), int(e.get("frame", 0))])
	quit()
