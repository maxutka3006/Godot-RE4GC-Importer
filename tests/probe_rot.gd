extends SceneTree
## Prints the world transform of every top level character of r120s00 at cut 1 frame 5, plus the
## camera, to see how the car body is turned relative to the road and to the view.

const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const CUT1_START := 19.0
const FPS := 29.97
const FRAME := 4


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(320, 180)
	var world := Node3D.new()
	root.add_child(world)

	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "texrender": false, "sound": false})
	print("R ok=", ev.get("ok", false))
	for e in imp.errors:
		print("R err ", e)
	var rn: Node3D = ev["root"]
	world.add_child(rn)

	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var t: float = CUT1_START + float(FRAME) / FPS
	ap.speed_scale = 0.0
	ap.play("cuts")
	ap.seek(t, true)
	ap.speed_scale = 0.0
	await process_frame

	print("R cam pos=%s rot=%s" % [cam.global_position, cam.global_rotation_degrees])
	var chars: Node3D = rn.find_child("Characters", true, false)
	if chars == null:
		print("R no Characters node")
		quit()
		return
	for c in chars.get_children():
		if c is Node3D:
			print("R %-12s pos=%s rot=%s" % [c.name,
					c.global_position.snapped(Vector3(0.01, 0.01, 0.01)),
					c.global_rotation_degrees.snapped(Vector3(0.1, 0.1, 0.1))])
	quit()
