extends SceneTree
## Keys that the car's position track carries around the cut 0 / cut 1 seam, with the hold_cuts
## option on and off. Prints the track itself instead of a sampled transform: a key at 18.9857 is
## the hold, and its absence is the straight line the timeline draws by itself.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"


func _initialize() -> void:
	await _go()


func _go() -> void:
	root.size = Vector2i(320, 180)
	for hold in [true, false]:
		var world := Node3D.new()
		root.add_child(world)
		var imp = EI.new()
		var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
				"fade_in": false, "texrender": false, "sound": false, "hold_cuts": hold})
		print("P2 hold=", hold, " member=", imp.hold_cuts, " ok=", ev.get("ok", false))
		var rn: Node3D = ev["root"]
		var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
		var anim: Animation = ap.get_animation("cuts")
		for tk in anim.get_track_count():
			var p := String(anim.track_get_path(tk))
			if not p.contains("obm1a00:position"):
				continue
			var n: int = anim.track_get_key_count(tk)
			var shown := 0
			for k in n:
				var t: float = anim.track_get_key_time(tk, k)
				if t > 18.80 and t < 19.10:
					print("P2   k t=%.4f v=%s" % [t, str(anim.track_get_key_value(tk, k))])
					shown += 1
			print("P2   keys=%d near_seam=%d" % [n, shown])
		world.queue_free()
		await process_frame
	print("P2 done")
	quit()
