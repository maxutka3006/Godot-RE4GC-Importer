extends SceneTree
## Why the event scene shows no characters: every visibility track of "cuts" with its first key, the
## character nodes' is_visible_in_tree, and two renders at 2.00 s — one as imported, one with the
## false keys at t=0 removed again. If the second render shows Leon, _hide_before_first_key is what
## hid him and it has to skip characters.
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/diag"

var ap: AnimationPlayer
var cam: Camera3D
var anim: Animation


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(1152, 648)
	DirAccess.make_dir_recursive_absolute(OUT)
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var opts := {"characters": true, "face_morphs": false, "hair": true, "coat": false,
			"filters": false, "lit_fallback": true, "sound": false, "weapon": true,
			"holster": false, "hair_gravity": 1.0,
			"anchors": {
				"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
				"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}}
	var res: Dictionary = imp.build_event_scene(EVD, opts)
	print("D ok=%s keys=%s" % [str(res.get("ok")), str(res.keys())])
	if not res.get("ok", false):
		quit(1)
		return
	var node: Node3D = res["root"]
	ap = res["player"]
	root.add_child(node)
	for c in node.get_children():
		if c is Camera3D:
			cam = c
	if cam != null:
		cam.current = true
		print("D cam=%s fov=%.2f" % [str(cam.global_position), cam.fov])
	anim = ap.get_animation("cuts")
	print("D anim tracks=%d len=%.3f" % [anim.get_track_count(), anim.length])
	var nvis := 0
	for i in range(anim.get_track_count()):
		var p := str(anim.track_get_path(i))
		if p.ends_with(":visible"):
			nvis += 1
			var n: int = anim.track_get_key_count(i)
			var ft: float = anim.track_get_key_time(i, 0) if n > 0 else -1.0
			var v0: Variant = anim.track_get_key_value(i, 0) if n > 0 else null
			print("D vis %-28s keys=%d first=%.3f v0=%s" % [p, n, ft, str(v0)])
	print("D vis_tracks=%d" % nvis)
	for ch in node.get_children():
		if ch is Node3D and ch is not Camera3D and ch is not AnimationPlayer:
			var sk := 0
			sk = _count_skel(ch)
			print("D node %-10s cls=%-14s vis=%s skel=%d pos=%s" % [str(ch.name), ch.get_class(),
					str(ch.is_visible_in_tree()), sk, str((ch as Node3D).global_position)])
	await _shot("a_2.00.png", 2.0)
	# undo the false keys: every visibility track that starts exactly at 0 loses that first key
	var removed := 0
	for i in range(anim.get_track_count()):
		if not str(anim.track_get_path(i)).ends_with(":visible"):
			continue
		if anim.track_get_key_count(i) > 1 and anim.track_get_key_time(i, 0) <= 0.0:
			anim.track_remove_key(i, 0)
			removed += 1
	print("D removed_zero_keys=%d" % removed)
	for ch in node.get_children():
		if ch is Node3D and ch is not Camera3D and ch is not AnimationPlayer:
			print("D after node %-10s vis=%s" % [str(ch.name), str(ch.is_visible_in_tree())])
	await _shot("b_2.00.png", 2.0)
	quit(0)


func _count_skel(n: Node) -> int:
	var k := 0
	for c in n.get_children():
		if c is Skeleton3D:
			k += 1
		k += _count_skel(c)
	return k


func _shot(fname: String, t: float) -> void:
	ap.play("cuts")
	ap.seek(t, true)
	ap.pause()
	for i in range(6):
		await process_frame
	var img: Image = root.get_texture().get_image()
	img.save_png(OUT + "/" + fname)
	print("D saved %s at %.2f" % [fname, t])
