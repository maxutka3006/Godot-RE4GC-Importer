extends SceneTree
## Which tracks the event gives the Ganado, and where any character jumps over the
## whole ten seconds (300 frames at 30 fps).

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"

func _initialize() -> void:
	_go()

func _go() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true})
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var anim: Animation = ap.get_animation("cuts")
	print("T tracks=%d len=%.3f" % [anim.get_track_count(), anim.length])
	for t in anim.get_track_count():
		var path := String(anim.track_get_path(t))
		if path.find("em1000") < 0 and path.find("pl0000") < 0:
			continue
		var n := anim.track_get_key_count(t)
		var t0 := anim.track_get_key_time(t, 0) if n > 0 else -1.0
		var t1 := anim.track_get_key_time(t, n - 1) if n > 0 else -1.0
		print("T %s type=%d keys=%d %.2f..%.2f" % [path, anim.track_get_type(t), n, t0, t1])
	ap.play("cuts")
	for i in 4:
		await process_frame
	var holder: Node = rn.find_child("Characters", true, false)
	var prev := {}
	for f in range(0, 301):
		ap.seek(float(f) / 30.0, true)
		await process_frame
		for nm in ["pl0000", "em1000"]:
			var n: Node3D = holder.get_node_or_null(nm)
			if n == null:
				continue
			var sk: Node = n.find_child("Skeleton3D", true, false)
			if sk == null:
				continue
			var b: Vector3 = sk.global_transform * sk.get_bone_pose_position(0)
			if prev.has(nm):
				var step: float = (b - (prev[nm] as Vector3)).length()
				if step > 0.05:
					print("JUMP f=%d t=%.2f %s step=%.3f -> %s" % [f, float(f) / 30.0, nm, step, str(b)])
			prev[nm] = b
	quit()
