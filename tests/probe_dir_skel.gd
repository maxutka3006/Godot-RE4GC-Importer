extends SceneTree
## How does Godot 4 address a bone from an Animation track? The importer writes
## "Characters/pl0000/Skeleton3D:parts_040" and nothing resolves (hit=0 miss=90). Ask Skeleton3D
## itself: which property names does it expose, and which of them an AnimationPlayer can drive.
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(320, 200)
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"sound": false, "room": false, "lights": false})
	var rn: Node3D = res["root"]
	root.add_child(rn)
	var sk: Skeleton3D = null
	for n in rn.find_children("*", "Skeleton3D", true, false):
		if (n as Skeleton3D).get_bone_count() > 50:
			sk = n
			break
	if sk == null:
		print("X no skeleton")
		quit()
		return
	print("X skel=%s bones=%d" % [sk.name, sk.get_bone_count()])
	# every property the skeleton advertises, looking for the bone ones
	var hits := 0
	for p in sk.get_property_list():
		var nm := String(p.get("name", ""))
		if nm.begins_with("bones/") or nm.begins_with("bone_") or nm == "parts_040":
			hits += 1
			if hits <= 6:
				print("X prop %s type=%d" % [nm, int(p.get("type", 0))])
	print("X bone_props=%d" % hits)
	for nm in ["parts_040", "bone_40", "bones/40/pose", "bones/40/rotation"]:
		print(("X get %s -> %s" % [nm, str(sk.get(nm))]).substr(0, 100))

	# can an AnimationPlayer drive a bone at all, and with which path?
	var player := AnimationPlayer.new()
	sk.get_parent().add_child(player)
	player.root_node = NodePath("..")
	var a := Animation.new()
	a.length = 2.0
	a.loop_mode = Animation.LOOP_NONE
	var cands := [
		["bones/40/pose", Animation.TYPE_ROTATION_3D],
		["bone_40", Animation.TYPE_ROTATION_3D],
		["parts_040", Animation.TYPE_ROTATION_3D],
		["bones/40/pose", Animation.TYPE_VALUE],
	]
	var idx := 0
	for c in cands:
		var t: int = a.add_track(int(c[1]))
		a.track_set_path(t, NodePath("Skeleton3D:%s" % c[0]))
		if int(c[1]) == Animation.TYPE_VALUE:
			a.track_insert_key(t, 0.0, Transform3D(Basis(), Vector3.ZERO))
			a.track_insert_key(t, 2.0, Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3.ZERO))
		else:
			a.track_insert_key(t, 0.0, Quaternion())
			a.track_insert_key(t, 2.0, Quaternion(Vector3.RIGHT, 1.0))
		print("X cand %d %s type=%d" % [idx, c[0], int(c[1])])
		idx += 1
	player.add_animation("probe", a)
	player.play("probe")
	player.seek(2.0, true)
	print("X pose40 after=%s" % str(sk.get_bone_pose(40)))
	print("X resolved=%s" % str(player.get_animation("probe").track_get_path(0)))
	# and the animation from the import, seeked to the same time
	var cuts: AnimationPlayer = null
	for n in rn.find_children("*", "AnimationPlayer", true, false):
		cuts = n
		break
	if cuts != null:
		cuts.play("cuts")
		cuts.seek(2.0, true)
		print("X cuts pose40=%s" % str(sk.get_bone_pose(40)))
	quit()
