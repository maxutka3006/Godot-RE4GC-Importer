extends SceneTree
## Drops a CharacterBody3D onto the SAT collision and reports where it lands: the point of
## sat_collision is that the room is walkable, not only visible.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const R101 := "/home/user/workspace/re4data/St1/r101.das"
const R100 := "/home/user/workspace/re4data/St1/r100.das"


func _initialize() -> void:
	await _run()


func _run() -> void:
	await _test("r101", R101, Vector3(-5.5, 12.0, 0.0))
	await _test("r100", R100, Vector3(-40.0, 12.0, -8.0))
	print("W done")
	quit()


func _test(tag: String, path: String, start: Vector3) -> void:
	var st: Dictionary = SL.load_stage(path)
	var res: Dictionary = RS.build(st, {"sat_collision": true, "textures": false})
	if not res.get("ok", false):
		print("W %s build_fail %s" % [tag, str(res.get("error", ""))])
		return
	var root: Node3D = res["root"]
	get_root().add_child(root)
	var body := CharacterBody3D.new()
	body.name = "Walker"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.70
	var cs := CollisionShape3D.new()
	cs.shape = cap
	body.add_child(cs)
	body.position = start
	root.add_child(body)
	print("W %s drop from y=%.2f at x=%.1f z=%.1f" % [tag, start.y, start.x, start.z])
	var landed := false
	for i in 180:
		await physics_frame
		body.velocity.y -= 9.8 / 60.0
		body.move_and_slide()
		if body.is_on_floor():
			print("W %s landed frame=%d y=%.3f start=%.2f" % [tag, i, body.position.y, start.y])
			landed = true
			break
	if not landed:
		print("W %s no_land y=%.3f still_falling" % [tag, body.position.y])
	root.queue_free()
	await process_frame
