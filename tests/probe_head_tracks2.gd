extends SceneTree
## The head bone (64) has zero rotation tracks while 60..63 have one each. Print every animated bone
## index and every track path that did not look like Skeleton3D:parts_<n>, so a naming mismatch
## cannot hide a head channel.
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _find_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_ap(c)
		if r != null:
			return r
	return null


func _go() -> void:
	root.size = Vector2i(320, 180)
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap := _find_ap(world)
	var an: Animation = null
	for nm in ap.get_animation_list():
		if String(nm) == "cuts":
			an = ap.get_animation(nm)
	var n: int = an.get_track_count()
	var idx: Array = []
	var odd: Array = []
	var other: Array = []
	for i in n:
		var p: String = String(an.track_get_path(i))
		var m: int = p.find("parts_")
		if m < 0:
			if other.size() < 8:
				other.append("%s|%d" % [p, an.track_get_type(i)])
			continue
		var tail: String = p.substr(m + 6)
		var cut: int = tail.find(":")
		if cut >= 0:
			tail = tail.substr(0, cut)
		if not tail.is_valid_int():
			if odd.size() < 8:
				odd.append(p)
			continue
		var b: int = int(tail)
		if an.track_get_type(i) == Animation.TYPE_ROTATION_3D and not idx.has(b):
			idx.append(b)
	idx.sort()
	print("C animated_rot_bones=%d" % idx.size())
	print("C rot_indices=%s" % str(idx))
	print("C head64_present=%s" % str(idx.has(64)))
	print("C odd_paths=%d other_paths=%d" % [odd.size(), other.size()])
	for s in other:
		print("O %s" % s)
	for s in odd:
		print("P %s" % s)
	quit()
