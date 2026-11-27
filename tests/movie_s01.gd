extends SceneTree
## The first 10 s of r120s01 as a continuous clip for Movie Maker Mode: the room built with
## `script_models` on, the event playing in real time (no seeking, so the fade of the room script
## runs on its own), the Console framing baked into the fov track once instead of scaled after
## every seek. Sound is not played here: the clip is muxed with bio4evt_031_000 afterwards.
##
## Fades of this event sit in cube4/src/st1/r120.cpp, the second event block: cut 0 frame 0 runs
## FadeSetW(0x80000002, 150, 0, 0) — black to clear over 150 frames — and the fade out is
## FadeSetW(2, 215, 0, 0) on cut 0xE frame 370, which is past the end of this clip.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r120s01.evd"
const ROOM := "/home/user/workspace/re4data/St1/r120.das"
const FOV_SCALE := 0.752
const SECONDS := 20.0
const FPS := 30.0
## 150 frames of the room script at 29.97 = 5.005 s.
const FADE_IN_START := 0.0
const FADE_TIME := 5.005


func _initialize() -> void:
	_go()


func _sky(world: Node3D) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.33, 0.43, 0.60)
	psm.sky_horizon_color = Color(0.70, 0.73, 0.76)
	psm.ground_horizon_color = Color(0.55, 0.54, 0.50)
	psm.ground_bottom_color = Color(0.16, 0.15, 0.14)
	sky.sky_material = psm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	world.add_child(we)


## The whole animation is authored at the console fov, and the game narrows it by 0.752 when it
## plays back on a 4:3 screen. Scaling the camera after a seek works for stills but not for
## playback: the fov track overwrites it on the next frame, so the keys are scaled once here.
func _bake_fov(ap: AnimationPlayer, anim_name: String, _cam: Camera3D) -> int:
	var anim: Animation = ap.get_animation(anim_name)
	if anim == null:
		return 0
	var n := 0
	for tk in anim.get_track_count():
		if anim.track_get_type(tk) != Animation.TYPE_VALUE:
			continue
		var path := String(anim.track_get_path(tk))
		if not path.ends_with(":fov"):
			continue
		for k in anim.track_get_key_count(tk):
			anim.track_set_key_value(tk, k, float(anim.track_get_key_value(tk, k)) * FOV_SCALE)
			n += 1
	return n


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	_sky(world)

	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": true, "fade_in_start": FADE_IN_START, "fade_time": FADE_TIME,
			"texrender": true, "texrender_cuts": "2,6", "sound": false})
	print("M event ok=", ev.get("ok", false))
	for e in imp.errors:
		print("M err ", e)
	var rn: Node3D = ev["root"]
	world.add_child(rn)

	var st = SL.load_stage(ROOM)
	var rr = RS.build(st, {"build_meshes": true, "textures": true, "empty_grey": true,
			"empty_alpha": true, "script_models": true, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	var s: Dictionary = rr.get("stats", {})
	print("M room meshes=%d tris=%d empty_tex=%d untextured=%d" % [
			int(s.get("meshes", -1)), int(s.get("triangles", -1)),
			int(s.get("empty_tex", -1)), int(s.get("untextured", -1))])
	rn.add_child(rr["root"])

	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	print("M ap=", ap != null, " cam=", cam != null)
	var keys := _bake_fov(ap, "cuts", cam)
	print("M fov keys=", keys, " first=", cam.fov)

	ap.play("cuts")
	ap.seek(0.0, true)
	var frames := 0
	var todo := int(SECONDS * FPS)
	while frames < todo:
		await process_frame
		frames += 1
		if frames % 60 == 0:
			print("M frame ", frames, " t=", "%.2f" % ap.current_animation_position)
	print("M done frames=", frames)
	quit()
