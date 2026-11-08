extends SceneTree
## How many entries of each tag does r100.das hold: the loader stops at the first SAT entry, so if
## the room carries one SAT per block the rest of the floor is simply never read.

const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH, {})
	var entries: Array = st.get("entries", [])
	print("T total=%d" % entries.size())
	var by_tag := {}
	for it in entries:
		var t: String = str(it.get("tag", ""))
		if not by_tag.has(t):
			by_tag[t] = []
		by_tag[t].append(int(it.get("size", 0)))
	var tags: Array = by_tag.keys()
	tags.sort()
	for t in tags:
		var sizes: Array = by_tag[t]
		if t == "SAT" or t == "EAT" or t == "SMD" or sizes.size() > 1:
			print("T %s n=%d sizes=%s" % [t, sizes.size(), str(sizes)])
	print("T done")
	quit()
