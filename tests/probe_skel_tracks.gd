extends SceneTree
## Leon renders but stands in the bind pose: does "cuts" carry the skeleton tracks at all, do their
## paths resolve to the Skeleton3D, and does the node answer the "jNN" properties they write?
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(320, 200)
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var opts := {"characters": true, "face_morphs": false, "hair": true, "coat": false,
			"filters": false, "sound": false, "weapon": true, "holster": false,
			"anchors": {
				"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
				"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}}
	var res: Dictionary = imp.build_event_scene(EVD, opts)
	var node: Node3D = res["root"]
	root.add_child(node)
	var ap: AnimationPlayer = res["player"]
	var a: Animation = ap.get_animation("cuts")
	var skel_tracks := 0
	var shown := 0
	var other := {}
	for i in range(a.get_track_count()):
		var p := str(a.track_get_path(i))
		var head := p.split(":")[0]
		if p.contains("Skeleton3D") and not p.contains("wep"):
			skel_tracks += 1
			if shown < 6:
				shown += 1
				print("R skel_track %s keys=%d type=%d enabled=%s" % [p,
						a.track_get_key_count(i), a.track_get_type(i),
						str(a.track_is_enabled(i))])
		elif p.contains("pl0000") or p.contains("em1000"):
			other[head] = int(other.get(head, 0)) + 1
	print("R skel_tracks=%d" % skel_tracks)
	for k in other:
		print("R other %s tracks=%d" % [k, other[k]])
	var skel: Skeleton3D = null
	for c in node.find_children("*", "Skeleton3D", true, false):
		if (c as Skeleton3D).get_bone_count() > 100:
			skel = c
	if skel == null:
		print("R no big skeleton")
		quit(1)
		return
	print("R skel=%s bones=%d script=%s" % [skel.name, skel.get_bone_count(),
			str(skel.get_script())])
	print("R has_j00=%s j40=%s" % [str(skel.get("j00")), str(skel.get("j40"))])
	var proxy := skel.get_node_or_null("anim_proxy")
	print("R proxy=%s" % str(proxy))
	for c in skel.get_children():
		if not (c is MeshInstance3D):
			print("R skelchild %s cls=%s" % [str(c.name), c.get_class()])
	var rest: Quaternion = skel.get_bone_rest(40).basis.get_rotation_quaternion()
	ap.play("cuts")
	ap.seek(2.0, true)
	ap.pause()
	await process_frame
	var now: Quaternion = skel.get_bone_pose_rotation(40)
	print("R bone40 rest=%s pose=%s angle=%.2f deg" % [str(rest), str(now),
			rad_to_deg(rest.angle_to(now))])
	var gb: int = 0
	for c in node.find_children("*", "MeshInstance3D", true, false):
		var m := c as MeshInstance3D
		if m.skin != null and m.is_visible_in_tree():
			gb += 1
	print("R visible_skinned_meshes=%d" % gb)
	quit(0)
