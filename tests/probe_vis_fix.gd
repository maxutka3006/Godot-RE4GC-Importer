extends SceneTree
## The late-prop fix, checked and shot: are the obm* models hidden before their first packet, and is
## the white card gone from the last second of the second cut? Renders the same 30 frames as
## frames/sh2/on/ (116..145, shadows on) so the two clips differ only by the fix.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/vis/"
const FPS := 29.97
const T := 4.838


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	# where do the late props sit on the timeline now
	var anim: Animation = ap.get_animation("cuts")
	for ti in anim.get_track_count():
		var p: String = String(anim.track_get_path(ti))
		if not p.contains("obm"):
			continue
		var kn: int = anim.track_get_key_count(ti)
		var ks: Array = []
		for k in mini(kn, 4):
			ks.append("%.2f=%s" % [anim.track_get_key_time(ti, k), str(anim.track_get_key_value(ti, k))])
		print("N %s keys=%d %s" % [p, kn, str(ks)])
	for nm in ["obm0500", "obm1000", "obm0300", "wep0200"]:
		var nt: Node3D = rn.find_child(nm, true, false) as Node3D
		if nt == null:
			print("N %s: not found" % nm)
			continue
		var vals: Array = []
		for t in [0.0, 4.838, 16.0]:
			ap.seek(t, true)
			await process_frame
			vals.append("%.2f=%s" % [t, str(nt.visible)])
		print("N vis %s %s" % [nm, str(vals)])
	# shadows on, as in the clip this one is compared with
	for l in rn.find_children("*", "Light3D", true, false):
		if String(l.name).begins_with("L"):
			l.shadow_enabled = true
			l.shadow_bias = 0.05
			l.shadow_normal_bias = 2.0
	var cuts: Array = []
	for i in anim.get_marker_count():
		var mn: String = String(anim.get_marker_name(i))
		if mn.begins_with("cut"):
			cuts.append({"t": anim.get_marker_time(i), "name": mn})
	cuts.sort_custom(func(a, b): return a["t"] < b["t"])
	var a_t: float = cuts[1]["t"]
	var b_t: float = cuts[2]["t"] if cuts.size() > 2 else anim.length
	var f0: int = int(ceil((b_t - 1.0) * FPS))
	var f1: int = int(floor(b_t * FPS)) - 1
	print("N second cut %.4f..%.4f frames %d..%d" % [a_t, b_t, f0, f1])
	for f in range(f0, f1 + 1):
		ap.seek(float(f) / FPS, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "r%04d.png" % f)
	print("N got=%.4f" % ap.current_animation_position)
	print("N done")
	quit()
