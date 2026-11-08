extends SceneTree
## The bone tracks resolve as nodes but the pose stays at identity. Where does the AnimationPlayer
## look for them: what is its root_node, what do the bone track paths actually say, and does a track
## built here at runtime on the same player move a bone?
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ANCHORS := {
	"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
	"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)},
}


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(320, 200)
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"sound": false, "room": false, "lights": false, "anchors": ANCHORS})
	var rn: Node3D = res["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = null
	for n in rn.find_children("*", "AnimationPlayer", true, false):
		ap = n
		break
	var sk: Skeleton3D = null
	for n in rn.find_children("*", "Skeleton3D", true, false):
		if (n as Skeleton3D).get_bone_count() > 50:
			sk = n
			break
	print("T player=%s root_node=%s resolves=%s" % [str(ap.get_path()), str(ap.root_node),
			str(ap.get_node_or_null(ap.root_node))])
	for a in ap.get_animation_list():
		print("T anim %s tracks=%d" % [str(a), ap.get_animation(a).get_track_count()])
	var ca: Animation = ap.get_animation("cuts")
	var types := {}
	var shown := 0
	for i in ca.get_track_count():
		var t: int = ca.track_get_type(i)
		types[t] = int(types.get(t, 0)) + 1
		if shown < 30:
			var p: NodePath = ca.track_get_path(i)
			print("T trk %d type=%d keys=%d node=%s sub=%s enabled=%s" % [i, t,
					ca.track_get_key_count(i), str(p.get_concatenated_names()),
					str(p.get_concatenated_subnames()), str(ca.track_is_enabled(i))])
			shown += 1
	print("T types=%s" % str(types))
	for b in [0, 1, 2, 10, 40]:
		print("T bone %d name=%s rest=%s" % [b, str(sk.get_bone_name(b)),
				str(sk.get_bone_rest(b).origin.snapped(Vector3.ONE * 0.01))])
	# a runtime animation on the same player, same kind of path, built by this probe
	var own := Animation.new()
	var tr: int = own.add_track(Animation.TYPE_VALUE)
	own.track_set_path(tr, NodePath("Characters/pl0000/Skeleton3D:bones/1/rotation"))
	own.track_insert_key(tr, 0.0, Quaternion.IDENTITY)
	own.track_insert_key(tr, 1.0, Quaternion(Vector3.RIGHT, 0.5))
	own.track_insert_key(tr, 2.0, Quaternion(Vector3.RIGHT, 0.5))
	own.length = 2.0
	ap.add_animation("ownprobe", own)
	ap.play("ownprobe")
	for i in 6:
		await process_frame
	ap.seek(1.5, true)
	await process_frame
	await process_frame
	print("T ownprobe bone1=%.1f deg pos=%.2f" % [
			rad_to_deg(sk.get_bone_pose_rotation(1).get_angle()), ap.current_animation_position])
	# and the event animation itself
	ap.play("cuts")
	for i in 6:
		await process_frame
	ap.seek(2.0, true)
	await process_frame
	await process_frame
	print("T cuts bone1=%.1f b10=%.1f pos=%.2f" % [
			rad_to_deg(sk.get_bone_pose_rotation(1).get_angle()),
			rad_to_deg(sk.get_bone_pose_rotation(10).get_angle()), ap.current_animation_position])
	quit()
