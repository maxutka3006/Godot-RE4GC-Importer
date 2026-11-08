extends SceneTree

const Evd := preload("res://re4/EvdImporter.gd")
const Fcv := preload("res://re4/FcvMotion.gd")
const Parser := preload("res://re4/RE4BinaryParser.gd")

func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var imp = Evd.new()
	var res: Dictionary = imp.build_event_scene("/home/user/workspace/re4data/Evd/r100s03.evd")
	if not res.ok:
		print("ERROR: ", res.error)
		quit(1)
		return
	var info: Dictionary = res.info
	print("cuts: ", info.cuts, " | animations: ", info.animations,
		" | frames total: ", info.total_frames, " | seconds: ", snappedf(info.seconds, 3),
		" | packets: ", info.packets)
	print("errors: ", imp.errors.size(), " warnings: ", imp.warnings.size())
	for w in imp.warnings.slice(0, 3):
		print("   warning: ", w)

	var root: Node3D = res.root
	var player: AnimationPlayer = res.player
	var cam: Camera3D = root.get_node("Camera3D")
	get_root().add_child(root)

	var lib := player.get_animation_library("")
	var names := lib.get_animation_list()
	print("first animations: ", names.slice(0, 3), "…")
	var cut1: Animation = lib.get_animation(String(names[0]))
	print("cut01: length ", cut1.length, " s (", cut1.length * info.fps, " frames), tracks ", cut1.get_track_count())
	var cuts_anim: Animation = lib.get_animation("cuts")
	print("cuts: length ", cuts_anim.length, " s, tracks ", cuts_anim.get_track_count(),
		" markers ", cuts_anim.get_marker_names().size())

	player.play("cuts")
	for f in [0, 10, 20, 35, 44]:
		player.seek(float(f) / info.fps, true)
		print("frame %3d: pos %s fov %.3f" % [f,
			"(" + str(snappedf(cam.position.x, 0.001)) + ", " + str(snappedf(cam.position.y, 0.001))
				+ ", " + str(snappedf(cam.position.z, 0.001)) + ")", cam.fov])

	# the stitch of the second cut: the camera must jump to the first frame of cam_s03_001
	player.seek(45.0 / info.fps, true)
	print("stitch of cuts 2 and 3: pos ", cam.position, " (frame 45 = the first frame of cam_s03_001)")

	# skeleton motions out of pl00.drs
	var drs: Dictionary = Parser.open_container("/home/user/workspace/re4data/em/pl00.drs")
	print("pl00.drs: ", drs.ok, " records ", drs.entries.size() if drs.ok else -1)
	var rot := 0
	var pos_t := 0
	var ik := 0
	var anims := 0
	var sk: Skeleton3D = null
	for e in drs.entries:
		if e.tag != "FCV":
			continue
		var m = Fcv.parse(e.data)
		if not m.ok or m.is_empty:
			continue
		var r: Dictionary = imp.skeleton_animation(m, "m%d" % e.index)
		rot += r.rot_tracks
		pos_t += r.pos_tracks
		ik += r.ik_skipped
		anims += 1
		if sk == null:
			sk = imp.make_skeleton(m)
			print("first motion: joints ", m.joints.size(), ", frames ", m.n_frames,
				", rot/pos/ik tracks ", r.rot_tracks, "/", r.pos_tracks, "/", r.ik_skipped)
	print("skeleton animations: ", anims, " | rot tracks ", rot, " | pos tracks ", pos_t,
		" | skipped IK pos ", ik)
	print("time: ", Time.get_ticks_msec() - t0, " ms")
	quit(0)
