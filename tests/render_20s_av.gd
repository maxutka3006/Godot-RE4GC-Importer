extends SceneTree
## Same 20 seconds as render_20s.gd, but with the cutscene sound wired the way the event timeline
## has it: an AudioStreamPlayer named CutsceneSound sitting at zero of the AnimationPlayer
## timeline. The wav is bio4evt_002 (cuts 0..1, 5 s), so a window that starts at 20 s carries
## silence — the player is seeked to the same point as the animation instead of restarting.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const WAV := "res://audio/bio4evt_002.wav"
const OUT := "/home/user/workspace/frames/s20av/"
const START := 0.0
const N := 600


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(960, 540)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	# the sound of the timeline, at zero of the event
	var aplayer := AudioStreamPlayer.new()
	aplayer.stream = load(WAV)
	aplayer.name = "CutsceneSound"
	rn.add_child(aplayer)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	ap.play("cuts")
	ap.seek(START, true)
	# the wav covers 0..5 s of the timeline; at 20 s it is already over, so the player stays stopped
	var wlen: float = aplayer.stream.get_length() if aplayer.stream != null else 0.0
	var audio_at := START
	if audio_at < wlen:
		aplayer.play(audio_at)
	print("S start=%.2f wav=%.2f audio_from=%.2f playing=%s cam=%s" % [START, wlen,
			audio_at, str(aplayer.playing), str(cam.global_position)])
	for f in N:
		ap.seek(START + float(f) / 30.0, true)
		await process_frame
		await process_frame
		if f % 120 == 0:
			print("V t=%.2f audio_pos=%.2f" % [START + float(f) / 30.0,
					aplayer.get_playback_position()])
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "s%04d.png" % f)
	print("S frames=%d" % N)
	quit()
