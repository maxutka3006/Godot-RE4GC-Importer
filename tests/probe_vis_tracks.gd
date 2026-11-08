extends SceneTree
## Lists the tracks of the whole-event animation, so the visibility keys per cut can be seen
## without opening the editor.

func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	if ps == null:
		print("NOSCENE")
		quit()
		return
	var sc: Node = ps.instantiate()
	var ap: AnimationPlayer = null
	var stack: Array = [sc]
	while not stack.is_empty() and ap == null:
		var n: Node = stack.pop_back()
		if n is AnimationPlayer:
			ap = n
		for c in n.get_children():
			stack.append(c)
	if ap == null:
		print("NOAP")
		quit()
		return
	var an: Animation = ap.get_animation("cuts")
	var vis := 0
	var val := 0
	var other := 0
	var shown := 0
	for i in an.get_track_count():
		var tp := String(an.track_get_path(i))
		match an.track_get_type(i):
			Animation.TYPE_VALUE:
				val += 1
				if tp.ends_with(":visible"):
					vis += 1
					if shown < 8:
						shown += 1
						var n: int = an.track_get_key_count(i)
						var k0 = an.track_get_key_value(i, 0)
						print("VIS %s keys=%d first=%.2f:%s" % [tp, n, an.track_get_key_time(i, 0), str(k0)])
			_:
				other += 1
	print("TRACKS total=%d value=%d visible=%d other=%d len=%.2f" % [
			an.get_track_count(), val, vis, other, an.length])
	sc.free()
	quit()
