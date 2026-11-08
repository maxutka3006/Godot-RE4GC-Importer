extends SceneTree
## Does the "Event sound" switch reach the importer? Builds the event twice, with the flag on and
## off, and counts the Audio Playback Tracks of the "cuts" animation.

const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	for want in [true, false]:
		var imp = EI.new()
		var r: Dictionary = imp.build_event_scene(EVD, {"sound": want})
		if not r.get("ok", false):
			print("T sound=%s err=%s" % [str(want), str(r.get("error", ""))])
			continue
		var lib: AnimationLibrary = r.player.get_animation_library("")
		var anim: Animation = lib.get_animation("cuts")
		var audio := 0
		var keys := 0
		for t in anim.get_track_count():
			if anim.track_get_type(t) == Animation.TYPE_AUDIO:
				audio += 1
				keys = anim.track_get_key_count(t)
		print("T sound=%s audio_tracks=%d keys=%d total_tracks=%d" % [
				str(want), audio, keys, anim.get_track_count()])
	quit()
