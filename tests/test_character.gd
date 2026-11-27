extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const FM = preload("res://re4/FcvMotion.gd")
const TP = preload("res://re4/TplTexture.gd")
const RC = preload("res://re4/Re4Character.gd")

func _initialize() -> void:
	var path := "res://../re4data/em/pl00.drs"
	var c: Dictionary = P.open_container(path)
	print("container ok=", c.get("ok", false), " err=", c.get("error", ""))
	var ents: Array = c.get("entries", [])
	if ents.is_empty():
		quit(1)
		return
	print("entry keys: ", ents[0].keys())
	var f := FileAccess.open(path, FileAccess.READ)
	var _raw: PackedByteArray = f.get_buffer(f.get_length())
	f.close()

	var bins: Array = []
	var tpls: Array = []
	var fcvs: Array = []
	for e in ents:
		var tag: String = str(e.get("tag", ""))
		var d: PackedByteArray = e.get("data", PackedByteArray())
		var ofs := 0
		var size := d.size()
		if d.is_empty():
			continue
		if tag == "BIN":
			bins.append({"ofs": ofs, "size": size, "d": d})
		elif tag == "TPL":
			tpls.append(d)
		elif tag == "FCV":
			fcvs.append(d)
	print("BIN ", bins.size(), " TPL ", tpls.size(), " FCV ", fcvs.size())

	var m: Dictionary = MB.parse(bins[0].d)
	print("BIN0 ok=", m.get("ok", false), " parts=", m.get("parts", []).size(), " tris=", MB.triangle_count(m) if m.get("ok", false) else -1)

	var texs: Array = []
	for t in tpls:
		texs.append_array(TP.palette_textures(t))
	print("текстур в палитре: ", texs.size())

	var mo = null
	for d in fcvs:
		var cand = FM.parse(d)
		if cand.ok and not cand.is_empty and cand.joints.size() > 1:
			mo = cand
			break
	if mo == null and not fcvs.is_empty():
		mo = FM.parse(fcvs[0])
	print("FCV ok=", mo.ok, " кадров=", mo.n_frames, " суставов=", mo.joints.size(), " камера=", mo.is_camera)

	var ch: Dictionary = RC.build(m, mo, "pl00_test", texs)
	print("character ok=", ch.get("ok", false), " err=", ch.get("error", ""))
	if ch.get("ok", false):
		print("костей ", ch.bones, " поверхностей ", ch.surfaces, " треков ", ch.tracks, " длина ", ch.duration)
		var root: Node3D = ch.root
		var skel: Skeleton3D = ch.skeleton
		# иерархия: у parts_002 (позвоночник) сколько детей
		var kids := 0
		for i in skel.get_bone_count():
			if skel.get_bone_parent(i) == 2:
				kids += 1
		print("детей у кости 2: ", kids, " | parent кости 5 = ", skel.get_bone_parent(5))
		var mi: MeshInstance3D = root.get_node("Mesh")
		print("skin bind count ", mi.skin.bind_count if mi.skin != null else -1, " | surfaces ", mi.mesh.get_surface_count())
		var ann: Animation = RC.animation(mo, "probe", 119)
		print("пробная анимация: треков ", ann.get_track_count(), " ключей в 0-м ", ann.track_get_key_count(0),
				" времена ", ann.track_get_key_time(0, 0) if ann.track_get_key_count(0) > 0 else -1.0,
				" ", ann.track_get_key_time(0, 1) if ann.track_get_key_count(0) > 1 else -1.0,
				" length=", ann.length)
		var pl: AnimationPlayer = ch.player
		if pl.has_animation(StringName("re4/pl00_test")):
			var a: Animation = pl.get_animation(StringName("re4/pl00_test"))
			var last := 0.0
			for ti in a.get_track_count():
				var kn := a.track_get_key_count(ti)
				if kn > 0:
					last = maxf(last, a.track_get_key_time(ti, kn - 1))
			print("анимация: треков ", a.get_track_count(), " length=", snappedf(a.length, 3), " последний ключ ", snappedf(last, 3), " с")
		# сохранить и прочитать обратно
		var ps := PackedScene.new()
		var err := ps.pack(root)
		print("pack err=", err)
		if err == OK:
			var out := "res://imported/pl00/pl00_char_test.tscn"
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://imported/pl00"))
			print("save err=", ResourceSaver.save(ps, out))
			var back = load(out)
			var r2 = back.instantiate()
			print("обратно: ", r2.get_child_count(), " детей, ", r2.get_node("Skeleton3D").get_bone_count(), " костей")
			r2.free()
	quit(0)
