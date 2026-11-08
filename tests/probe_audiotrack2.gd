extends SceneTree
## Does the Audio Playback Track actually hand the stream to its player while the animation runs?

const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": false})
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var ap: AnimationPlayer = ev["player"]
	var pl: AudioStreamPlayer = rn.find_child("EventAudio", true, false)
	ap.play("cuts")
	for i in 40:
		await process_frame
		if i % 10 == 0:
			print("B i=%d pos=%.3f playing=%s stream=%s apos=%.3f" % [i,
					ap.current_animation_position, str(pl.playing), str(pl.stream != null),
					pl.get_playback_position()])
	print("B end pos=%.3f stream=%s" % [ap.current_animation_position, str(pl.stream != null)])
	quit()
