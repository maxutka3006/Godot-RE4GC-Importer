extends SceneTree
## Which motion bins the event carries, and whether they parse as motions: the test data for the
## model import needs a real .mot, and the event's own bins are the only ones in this extract.
const EI = preload("res://re4/EvdImporter.gd")


func _initialize() -> void:
	var a: Dictionary = EI.evd_assets("/home/user/workspace/re4data/Evd/r100s03.evd")
	var mots: Array = []
	for k in a.keys():
		mots.append(k)
	mots.sort()
	print("M assets=%d" % a.size())
	for k in mots:
		if String(k).begins_with("event/"):
			continue
		print("M %s %d" % [k, (a[k] as PackedByteArray).size()])
	quit()
