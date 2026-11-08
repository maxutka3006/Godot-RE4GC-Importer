extends SceneTree
## Is the cutscene wav now an Audio Playback Track of the "cuts" animation, with its key at 0.0?

const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": false})
	if not ev.get("ok", false):
		print("A build failed: %s" % ev.get("error", ""))
		quit()
		return
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var ap: AnimationPlayer = ev["player"]
	var anim: Animation = ap.get_animation("cuts")
	print("A tracks=%d" % anim.get_track_count())
	for t in anim.get_track_count():
		if anim.track_get_type(t) == Animation.TYPE_AUDIO:
			var kn: int = anim.track_get_key_count(t)
			print("A audio track=%d path=%s keys=%d" % [t, String(anim.track_get_path(t)), kn])
			for k in kn:
				print("A key%d t=%.4f stream=%s" % [k, anim.track_get_key_time(t, k),
						str(anim.audio_track_get_key_stream(t, k) != null)])
	var pl: Node = rn.find_child("EventAudio", true, false)
	print("A player node=%s" % ("нет" if pl == null else String(pl.name)))
	ap.play("cuts")
	ap.pause()
	ap.seek(0.0, true)
	for i in 3:
		await process_frame
	if pl != null:
		print("A after seek playing=%s stream=%s pos=%.3f" % [str(pl.playing),
				str(pl.stream != null), pl.get_playback_position()])
	print("A errors=%s" % str(imp.errors))
	quit()
