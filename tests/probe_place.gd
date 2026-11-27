extends SceneTree
## Where the characters of r100s03 actually stand: every "head" node with its character, before any
## seek and after seeking into the first cut. Two models on one spot means the placement never ran,
## not that the event put them there.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var imp = EI.new()
	var res: Dictionary = imp.build_characters(EVD, {"face_morphs": false})
	if not res.get("ok", false):
		print("P fail %s" % String(res.get("error", "")))
		quit()
		return
	var rn: Node3D = res.get("root", null)
	root.add_child(rn)
	await process_frame
	_dump("before")
	var ap: AnimationPlayer = null
	for n in rn.find_children("*", "AnimationPlayer", true, false):
		ap = n as AnimationPlayer
		break
	if ap == null:
		print("P no AnimationPlayer")
		quit()
		return
	var list: PackedStringArray = ap.get_animation_list()
	print("P anims=%s" % str(list))
	var nm := String(list[0]) if list.size() > 0 else ""
	if nm == "":
		quit()
		return
	ap.speed_scale = 0.0
	ap.play(nm)
	print("P len=%.3f" % ap.current_animation_length)
	for t in [0.0, 1.0, 3.0, 6.0]:
		ap.seek(t, true)
		await process_frame
		_dump("t=%.1f" % t)
	var a: Animation = ap.get_animation(nm)
	var places := 0
	for i in a.get_track_count():
		var p := String(a.track_get_path(i))
		if p.contains("Characters") and p.ends_with("position"):
			places += 1
			print("P track %s keys=%d" % [p, a.track_get_key_count(i)])
	print("P placement tracks=%d" % places)
	quit()


func _dump(tag: String) -> void:
	var heads: Array = []
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if String(mi.name) != "head":
			continue
		var who := "?"
		var p: Node = mi
		while p != null:
			if String(p.name).begins_with("pl") or String(p.name).begins_with("em") \
					or String(p.name).begins_with("obm"):
				who = String(p.name)
				break
			p = p.get_parent()
		var g: Vector3 = mi.global_transform.origin
		heads.append("%s at %.3f,%.3f,%.3f" % [who, g.x, g.y, g.z])
	print("P %-8s %s" % [tag, " | ".join(heads)])
