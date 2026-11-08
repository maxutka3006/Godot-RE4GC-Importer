extends SceneTree
## Is the cutscene audio a real resource now (imported), and does AudioStreamPlayer advance on it?


func _initialize() -> void:
	_go()


func _go() -> void:
	var s: AudioStream = load("res://audio/bio4evt_002.wav")
	if s == null:
		print("A null")
		quit()
		return
	print("A class=%s len=%.3f" % [s.get_class(), s.get_length()])
	var p := AudioStreamPlayer.new()
	p.stream = s
	root.add_child(p)
	p.play()
	for i in 200:
		await process_frame
	print("A playing=%s pos=%.3f" % [str(p.playing), p.get_playback_position()])
	quit()
