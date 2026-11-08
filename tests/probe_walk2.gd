extends SceneTree
## r100's ground is sparse (392 polygons over 240 m), so one drop proves nothing: sample several
## points along the road and report which of them have a floor under them.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const R100 := "/home/user/workspace/re4data/St1/r100.das"

const SPOTS := [
	Vector3(-120.0, 12.0, 0.0),
	Vector3(-100.0, 12.0, -8.0),
	Vector3(-80.0, 12.0, -8.0),
	Vector3(-60.0, 12.0, -8.0),
	Vector3(-40.0, 12.0, -8.0),
	Vector3(-20.0, 12.0, -4.0),
	Vector3(0.0, 12.0, 0.0),
	Vector3(40.0, 12.0, 5.0),
]


func _initialize() -> void:
	await _run()


func _run() -> void:
	var st: Dictionary = SL.load_stage(R100)
	var res: Dictionary = RS.build(st, {"sat_collision": true, "textures": false})
	if not res.get("ok", false):
		print("V build_fail %s" % str(res.get("error", "")))
		quit()
		return
	var root: Node3D = res["root"]
	get_root().add_child(root)
	var hit := 0
	for spot in SPOTS:
		var y: float = await _drop(root, spot)
		if y > -900.0:
			hit += 1
		print("V spot x=%.0f z=%.0f -> floor_y=%.2f %s" % [
			spot.x, spot.z, y, "OK" if y > -900.0 else "нет пола"])
	print("V landed %d of %d" % [hit, SPOTS.size()])
	print("V done")
	quit()


func _drop(root: Node3D, spot: Vector3) -> float:
	var body := CharacterBody3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.70
	var cs := CollisionShape3D.new()
	cs.shape = cap
	body.add_child(cs)
	body.position = spot
	root.add_child(body)
	var out := -1000.0
	for i in 240:
		await physics_frame
		body.velocity.y -= 9.8 / 60.0
		body.move_and_slide()
		if body.is_on_floor():
			out = body.position.y - 0.85
			break
	body.queue_free()
	await process_frame
	return out
