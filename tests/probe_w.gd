extends SceneTree

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node3D = ps.instantiate()
	root.add_child(sc)
	for i in 3:
		await process_frame
	var ap: AnimationPlayer = null
	for n in sc.get_children():
		if n is AnimationPlayer:
			ap = n
	if ap == null:
		print("no player")
		return
	print("player=", ap.name)
	for lib in ap.get_animation_library_list():
		var al := ap.get_animation_library(lib)
		for nm in al.get_animation_list():
			var a: Animation = al.get_animation(nm)
			var nw := 0
			for t in a.get_track_count():
				var p := String(a.track_get_path(t))
				if not p.contains(":w"):
					continue
				nw += 1
				var n := a.track_get_key_count(t)
				var mn := 1e9
				var mx := -1e9
				for k in n:
					var v: float = a.track_get_key_value(t, k)
					mn = minf(mn, v)
					mx = maxf(mx, v)
				print("W %s keys=%d min=%.3f max=%.3f t16=%.3f t26=%.3f t36=%.3f t66=%.3f" % [p, n, mn, mx, _at(a, t, 1.6), _at(a, t, 2.6), _at(a, t, 3.6), _at(a, t, 6.6)])
			print("anim %s/%s tracks=%d w=%d" % [lib, nm, a.get_track_count(), nw])

func _at(a: Animation, t: int, time: float) -> float:
	var n := a.track_get_key_count(t)
	if n == 0:
		return 0.0
	var prev := a.track_get_key_time(t, 0)
	var pv: float = a.track_get_key_value(t, 0)
	if time <= prev:
		return pv
	for k in range(1, n):
		var kt := a.track_get_key_time(t, k)
		var kv: float = a.track_get_key_value(t, k)
		if time <= kt:
			var f := 0.0 if kt == prev else (time - prev) / (kt - prev)
			return lerpf(pv, kv, f)
		prev = kt
		pv = kv
	return pv
