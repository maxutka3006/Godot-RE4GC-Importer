extends SceneTree
## The Ganado's anchor yaw: the same event built twice, once with the room anchor's -79.638 deg and
## once with no yaw at all, rendered at the third and the fifth cut. Prints the node's world yaw and
## the direction from his hips to his head so the turn is checkable by numbers, not only by eye.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/yaw2/"
const TIMES := [4.94, 12.412]


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(1152, 648)
	await _one("minus", -79.638)
	await _one("zero", 0.0)
	await _one("plus", 79.638)
	print("Y done")
	quit()


func _one(tag: String, yaw_deg: float) -> void:
	var world := Node3D.new()
	world.name = "W_" + tag
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var anchors: Dictionary = EI.event_anchors("r100s03").duplicate(true)
	if anchors.has("em1000"):
		anchors["em1000"]["rot"] = Vector3(0.0, yaw_deg, 0.0)
	var res: Dictionary = imp.build_event_scene(EVD, {"characters": true, "face_morphs": true,
			"hair": false, "coat": false, "filters": false, "sound": false, "weapon": true,
			"holster": false, "room": false, "lights": false, "anchors": anchors})
	if not res.get("ok", false):
		print("Y %s fail %s" % [tag, res.get("error", "")])
		return
	var rn: Node3D = res["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": true, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	var room: Node3D = rr["root"]
	room.name = "Room_r100"
	rn.add_child(room)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	for i in 6:
		await process_frame
	var em: Node3D = rn.find_child("em1000", true, false)
	for t in TIMES:
		ap.seek(float(t), true)
		for i in 3:
			await process_frame
		var yaw := 0.0
		var lean := 0.0
		if em != null:
			yaw = rad_to_deg(em.global_rotation.y)
			var sk: Skeleton3D = em.find_child("Skeleton3D", true, false)
			if sk != null:
				var hip: Vector3 = sk.global_transform * sk.get_bone_global_pose(0).origin
				var top := hip
				for b in sk.get_bone_count():
					var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(b).origin
					if p.y > top.y:
						top = p
				var v := top - hip
				lean = rad_to_deg(atan2(Vector2(v.x, v.z).length(), v.y))
				print("Y %s t=%.2f em_yaw=%.1f hip=(%.2f, %.2f, %.2f) top=(%.2f, %.2f, %.2f) lean=%.1f" % [
						tag, float(t), yaw, hip.x, hip.y, hip.z, top.x, top.y, top.z, lean])
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(OUT + "%s_%.2f.png" % [tag, float(t)])
		print("Y %s saved %.2f" % [tag, float(t)])
	world.queue_free()
	await process_frame
