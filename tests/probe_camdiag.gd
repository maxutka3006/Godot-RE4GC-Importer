extends SceneTree
## Why the sequential seek shows a wide shot: compare the camera transform after a single seek and
## after the stepped loop.

const T := 7.0


func _find_ap(n: Node, out: Array) -> void:
	if n is AnimationPlayer:
		out.append(n)
	for c in n.get_children():
		_find_ap(c, out)


func _cam(sc: Node) -> Camera3D:
	var stack: Array = [sc]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Camera3D:
			return n
		for c in n.get_children():
			stack.append(c)
	return null


func _run(stepped: bool) -> void:
	var sc: Node = (load("res://imported/r100s03_cuts.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	var aps: Array = []
	_find_ap(sc, aps)
	var ap: AnimationPlayer = aps[0]
	ap.play("cuts")
	if stepped:
		var cur := 0.0
		for i in int(T * 60.0):
			cur += 1.0 / 60.0
			ap.seek(cur, true)
			await process_frame
	else:
		ap.seek(T, true)
		for i in 5:
			await process_frame
	await RenderingServer.frame_post_draw
	var c := _cam(sc)
	print("%s cam=%s pos=%s cur=%s ap_assigned=%s" % ["STEP" if stepped else "JUMP",
			str(c != null), str(c.global_position if c != null else Vector3.ZERO),
			str(c.current if c != null else false), ap.assigned_animation])
	sc.queue_free()
	for i in 3:
		await process_frame


func _initialize() -> void:
	await _run(false)
	await _run(true)
	quit()
