extends SceneTree
## Does the `cuts` animation carry rotation tracks for the spine and the head? The chain breakdown
## showed the head bone's own local rotation is exactly zero and its 10.02 deg tilt comes from
## bones 60..63, so either the animation has no head track at all, or we drop it on import.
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
	if ap == null:
		print("C missing AnimationPlayer")
		quit()
		return
	print("C ap=%s anims=%s" % [str(ap.name), str(ap.get_animation_list())])
	var an: Animation = null
	for nm in ap.get_animation_list():
		if String(nm) == "cuts":
			an = ap.get_animation(nm)
	if an == null:
		print("C no cuts animation")
		quit()
		return
	var n: int = an.get_track_count()
	print("C tracks=%d len=%.4f" % [n, an.length])
	var rot := {}
	var pos := {}
	for i in n:
		var p: String = String(an.track_get_path(i))
		var m: int = p.find("parts_")
		if m < 0:
			continue
		var tail: String = p.substr(m + 6)
		var cut: int = tail.find(":")
		if cut >= 0:
			tail = tail.substr(0, cut)
		if not tail.is_valid_int():
			continue
		var b: int = int(tail)
		var t: int = an.track_get_type(i)
		if t == Animation.TYPE_ROTATION_3D:
			rot[b] = int(rot.get(b, 0)) + 1
		elif t == Animation.TYPE_POSITION_3D:
			pos[b] = int(pos.get(b, 0)) + 1
	print("C rot_tracks=%d pos_tracks=%d" % [rot.size(), pos.size()])
	for b in [0, 60, 61, 62, 63, 64, 65]:
		print("C bone=%d rot=%d pos=%d" % [b, int(rot.get(b, 0)), int(pos.get(b, 0))])
	quit()
