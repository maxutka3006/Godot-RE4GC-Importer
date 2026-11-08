extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")


func _initialize() -> void:
	var path := "res://../re4data/Evd/r100s03.evd"
	var t0 := Time.get_ticks_msec()
	var rm: Dictionary = EI.new().read_models(path)
	print("models=%d in %d ms" % [(rm.get("models", []) as Array).size(),
			Time.get_ticks_msec() - t0])
	for m in rm.get("models", []):
		var cs := []
		for e in (m.get("mots", []) as Array):
			cs.append(int(e["cut"]))
		print("  %-8s oya=%-8s part=%-3d mots=%s" % [String(m["name"]), String(m.get("oya", "")),
				int(m.get("attach_part", -1)), str(cs)])
	var t1 := Time.get_ticks_msec()
	var sc: Dictionary = EI.new().build_event_scene(path, {"characters": true})
	print("scene in %d ms ok=%s" % [Time.get_ticks_msec() - t1, str(sc.get("ok"))])
	if not sc.get("ok", false):
		return
	var info: Dictionary = sc["info"]
	for p in info.get("placed", []):
		print("  %-8s parts=%-2d bones=%-3d attached=%-2d mots=%-2d part=%d" % [String(p["name"]),
				int(p["parts"]), int(p["bones"]), int(p["attached"]), int(p["mots"]),
				int(p["attach_part"])])
	for s in info.get("skipped", []):
		print("  skip: ", s)
	var a: Animation = (sc["player"] as AnimationPlayer).get_animation("cuts")
	var paths := {}
	for t in a.get_track_count():
		var p := String(a.track_get_path(t))
		paths[p] = int(paths.get(p, 0)) + 1
	var dup := 0
	for k in paths:
		if int(paths[k]) > 1:
			dup += 1
			print("  DUP ", k, " x", int(paths[k]))
	print("tracks=%d paths=%d dup=%d len=%.3f" % [a.get_track_count(), paths.size(), dup, a.length])
	for tn in ["Camera3D:position", "Characters/pl0000:visible", "Characters/em1000:visible",
			"Characters/wep0200:visible", "Characters/pl0000:position"]:
		var ti: int = a.find_track(NodePath(tn), Animation.TYPE_VALUE)
		if ti < 0:
			ti = a.find_track(NodePath(tn), Animation.TYPE_POSITION_3D)
		if ti < 0:
			print("  no track ", tn)
			continue
		var n := a.track_get_key_count(ti)
		var first = a.track_get_key_value(ti, 0) if n > 0 else "-"
		print("  %-30s keys=%-4d first=%s" % [tn, n, str(first)])
