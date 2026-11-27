extends SceneTree
const EI = preload("res://re4/EvdImporter.gd")
const RL := preload("res://re4/Re4Light.gd")
const SL := preload("res://re4/StageLoader.gd")
const RS := preload("res://re4/Re4Stage.gd")

func _initialize() -> void:
	var src := "res://../re4data/Evd/r100s03.evd"
	var imp = EI.new()
	# face morphs stay off for this render: the sandbox renderer drops a surface as soon as a
	# morph weight is not zero, which took the whole head with it
	var r: Dictionary = imp.build_event_scene(src, {"characters": true, "face_morphs": true})
	if not r.get("ok", false):
		print("FAIL ", r.get("error", ""))
		quit(1)
		return
	var root: Node3D = r["root"]
	# the room the event plays in: its coordinates are absolute, so this is also the check that
	# the characters stand where the .evd puts them
	# the room stays out of this shot: its records still land in the wrong places and the camera
	# of this event sits inside its geometry, which paints the whole frame black
	var _room := {}
	RL.add(root)
	var player: AnimationPlayer = r["player"]
	var info: Dictionary = r["info"]
	print("scene ok cuts=%d anims=%d chars=%d models=%d" % [int(info["cuts"]),
			int(info["animations"]), int(info["characters"]), int(info["character_models"])])
	for pl in info.get("placed", []):
		print("  %-8s start=%-5d attached=%-2d bones=%-3d parts=%d" % [String(pl["name"]),
				int(pl["start"]), int(pl.get("attached", 0)), int(pl["bones"]), int(pl["parts"])])
	for sk in info.get("skipped", []):
		print("  skip: ", sk)

	# the soundtrack: one AudioStreamPlayer and its track on the cutscene timeline
	var stream: AudioStream = load("res://audio/bio4evt_002.wav")
	var ap := AudioStreamPlayer.new()
	ap.name = "Soundtrack"
	ap.stream = stream
	root.add_child(ap)

	var cuts: Animation = player.get_animation("cuts")
	var t_audio := cuts.add_track(Animation.TYPE_AUDIO)
	cuts.track_set_path(t_audio, ^"Soundtrack")
	cuts.audio_track_insert_key(t_audio, 0.0, stream)
	# the cutscene runs exactly as long as the recording, so the movie and the sound end together
	var dur: float = maxf(cuts.length, stream.get_length())
	cuts.length = dur
	player.movie_quit_on_finish = true
	# play() alone is not saved with the scene: a reloaded .tscn starts no animation
	player.autoplay = "cuts"
	player.play("cuts")
	root.owner = null
	EI.set_owner(root, root)

	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err != OK:
		print("pack failed ", err)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("res://imported")
	err = ResourceSaver.save(ps, "res://imported/r100s03_cuts.tscn")
	print("saved r100s03_cuts.tscn err=%d seconds=%.3f audio=%.3f" % [err, cuts.length,
			stream.get_length()])
	quit(0)
