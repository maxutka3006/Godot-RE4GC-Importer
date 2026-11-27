extends SceneTree
## The visibility tracks of the r100s03 cuts that touch a head: which node they drive and what the
## keys say. Both heads are off at every second, so something switched them off and never back on.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var a: Animation = ap.get_animation("cuts")
	print("T tracks=%d len=%.3f" % [a.get_track_count(), a.length])
	var shown := 0
	for i in a.get_track_count():
		var p := String(a.track_get_path(i))
		if not p.to_lower().contains("head"):
			continue
		shown += 1
		var kind := a.track_get_type(i)
		var keys := a.track_get_key_count(i)
		var vals: Array = []
		for k in mini(keys, 6):
			vals.append("%.2f=%s" % [a.track_get_key_time(i, k), str(a.track_get_key_value(i, k))])
		print("T %d %s type=%d keys=%d %s" % [i, p, kind, keys, " ".join(vals)])
	print("T head tracks=%d" % shown)
	# any node still switched off after the seek, next to a head that was never keyed
	var off: Array = []
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree():
			continue
		off.append(String(mi.name))
	print("T visible meshes=%d" % off.size())
	quit()
