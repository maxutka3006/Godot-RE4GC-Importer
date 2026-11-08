extends SceneTree
## The model import with the Animations toggle, end to end: em10.drs entry 440 (the Ganado body) built
## through the plugin's own static helpers, saved, read back, and posed by its first animation.
const P = preload("res://re4/RE4BinaryParser.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const TP = preload("res://re4/TplTexture.gd")
const PG = preload("res://addons/re4_importer/plugin.gd")

const DRS := "/home/user/workspace/re4data/em/em10.drs"
const OUT := "res://imported/_probe/em10_bin440.tscn"


func _initialize() -> void:
	_run()


func _own(n: Node, o: Node) -> void:
	for c in n.get_children():
		c.owner = o
		_own(c, o)


func _run() -> void:
	var c: Dictionary = P.open_container(DRS)
	var bin := PackedByteArray()
	var tpl := PackedByteArray()
	for e in c.get("entries", []):
		if int(e.index) == 440 and String(e.tag) == "BIN":
			bin = e.data
		elif int(e.index) == 441 and String(e.tag) == "TPL":
			tpl = e.data
	print("A bin=%d tpl=%d" % [bin.size(), tpl.size()])
	var m: Dictionary = MB.parse(bin)
	print("A parts=%d tris=%d" % [m.parts.size(), MB.triangle_count(m)])
	var texs: Array = TP.palette_textures(tpl)
	var t0 := Time.get_ticks_msec()
	var motions: Array = PG.model_motions(DRS, (m.get("heads", []) as Array).size())
	print("A motions=%d ms=%d" % [motions.size(), Time.get_ticks_msec() - t0])
	if motions.size() > 0:
		print("A first=%s frames=%d joints=%d" % [String(motions[0]["name"]),
				int(motions[0]["motion"].n_frames), (motions[0]["motion"] as Object).joints.size()])
	var t1 := Time.get_ticks_msec()
	var r: Dictionary = PG.build_rig(m, texs, motions, "Model_em10")
	print("A rig ok=%s bones=%d animations=%d ms=%d" % [r.get("ok", false), int(r.get("bones", 0)),
			int(r.get("animations", 0)), Time.get_ticks_msec() - t1])
	if not r.get("ok", false):
		quit()
		return
	var root: Node3D = r["root"]
	var player: AnimationPlayer = null
	var skel: Skeleton3D = null
	for ch in root.get_children():
		if ch is AnimationPlayer:
			player = ch
		elif ch is Skeleton3D:
			skel = ch
	print("A player=%s arm=%s skel=%s bones=%d" % [player != null,
			"" if player == null else String(player.autoplay), skel != null,
			-1 if skel == null else skel.get_bone_count()])
	get_root().add_child(root)
	await process_frame
	if player != null:
		var list: Array = player.get_animation_list()
		print("A anims=%d" % list.size())
		var nm: String = String(list[0]) if not list.is_empty() else ""
		if nm != "":
			var an: Animation = player.get_animation(nm)
			player.play(nm)
			player.seek(0.0, true)
			await process_frame
			var a0: float = 0.0
			var a1: float = 0.0
			if skel != null:
				a0 = skel.get_bone_pose_rotation(1).get_angle()
			player.seek(an.length * 0.5, true)
			await process_frame
			if skel != null:
				a1 = skel.get_bone_pose_rotation(1).get_angle()
			print("A anim=%s len=%.3f tracks=%d bone1 deg t0=%.1f mid=%.1f" % [nm, an.length,
					an.get_track_count(), rad_to_deg(a0), rad_to_deg(a1)])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	# PackedScene keeps only nodes whose owner is the root (the plugin does the same)
	_own(root, root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	var saved := ResourceSaver.save(ps, OUT)
	print("A pack=%d save=%d" % [err, saved])
	var back = load(OUT)
	if back != null:
		var inst = (back as PackedScene).instantiate()
		var p2: AnimationPlayer = null
		for ch in inst.get_children():
			if ch is AnimationPlayer:
				p2 = ch
		print("A reload anims=%d autoplay=%s" % [-1 if p2 == null else p2.get_animation_list().size(),
				"" if p2 == null else String(p2.autoplay)])
		inst.free()
	quit()
