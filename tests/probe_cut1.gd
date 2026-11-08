extends SceneTree
## Cut 1 (event frames 0..44) frame by frame: the character node's own position track and the root
## bone, to see where the first cut loses its start.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const FPS := 29.97


func _initialize() -> void:
	_go()


func _bone(n: Node) -> Vector3:
	var sk: Node = n.find_child("Skeleton3D", true, false) if n != null else null
	if sk == null:
		return Vector3.ZERO
	return sk.global_transform * sk.get_bone_pose_position(0)


func _go() -> void:
	root.size = Vector2i(320, 180)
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
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var holder: Node = rn.find_child("Characters", true, false)
	var leon: Node3D = holder.get_node_or_null("pl0000")
	ap.play("cuts")
	for i in 4:
		await process_frame
	var anim: Animation = ap.get_animation("cuts")
	for t in anim.get_track_count():
		var p := String(anim.track_get_path(t))
		if p.begins_with("Characters/pl0000/Skeleton3D:") \
				and anim.track_get_type(t) == Animation.TYPE_POSITION_3D:
			var v0: Vector3 = anim.position_track_interpolate(t, 1.4681)
			if abs(v0.z + 34.21) < 0.06:
				var kn: int = anim.track_get_key_count(t)
				print("N DRV %s keys=%d last_t=%.4f at1.4681=%s at1.5015=%s" % [p, kn,
						anim.track_get_key_time(t, kn - 1) if kn > 0 else -1.0, str(v0),
						str(anim.position_track_interpolate(t, 1.5015))])
	for f in range(38, 62):
		ap.seek(float(f) / FPS, true)
		await process_frame
		await process_frame
		print("N f=%02d t=%.3f node=%s bone=%s" % [f, float(f) / FPS,
				str(leon.position), str(_bone(leon))])
		if f >= 43 and f <= 45:
			var sk: Node = leon.find_child("Skeleton3D", true, false)
			print("N   pose=%s sk_origin=%s sk_scale=%s" % [
					str(sk.get_bone_pose_position(0)), str(sk.global_transform.origin),
					str(sk.scale)])
	print("N done")
	quit()
