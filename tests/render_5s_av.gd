extends SceneTree
## The first 5 seconds of r100s03 with the event's own sound: room r100, the event's characters and
## the cut camera. The importer puts the wav into the timeline as an Audio Playback Track with its
## key at 0.0, so the sound starts with the first cut; the player is paused and every frame is
## seeked, which keeps the render frame-exact.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/s5av/"
const FPS := 29.97
const N := 150


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false, "sound": true})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var ca: Animation = ap.get_animation("cuts")
	var atracks := 0
	var akeys := 0
	var astream := false
	for i in ca.get_track_count():
		if ca.track_get_type(i) == Animation.TYPE_AUDIO:
			atracks += 1
			akeys = ca.track_get_key_count(i)
			if akeys > 0:
				astream = ca.audio_track_get_key_stream(i, 0) != null
	var ap_node := rn.find_child("EventAudio", true, false)
	print("V tracks=%d audio=%d keys=%d stream=%s len=%.4f node=%s" % [
			ca.get_track_count(), atracks, akeys, str(astream), ca.length, str(ap_node != null)])
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	for f in N:
		ap.seek(float(f) / FPS, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		if f < 3 or f % 50 == 0:
			print("V f=%d want=%.4f got=%.4f" % [f, float(f) / FPS, ap.current_animation_position])
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "r%04d.png" % f)
	print("V done %d" % N)
	quit()
