extends SceneTree
## The camera fov of r100s03 with and without the GameCube framing: the game itself projects at 4:3
## and calls the track angle Fovy (`camera.cpp:98`, `cam_motion.cpp:95`), so the raw value is the
## vertical angle of a 4:3 frame; with the toggle on Godot gets the horizontal one and KEEP_WIDTH.
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _dump(tag: String, opts: Dictionary) -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, opts)
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	var out: Array = []
	for t in [0.0, 8.0, 21.05, 22.05, 39.5]:
		ap.seek(t, true)
		out.append("%.2f:%.2f" % [t, cam.fov])
	print("V %s keep=%d fov=%s" % [tag, cam.keep_aspect, " ".join(out)])
	rn.queue_free()


func _go() -> void:
	await process_frame
	_dump("plain", {"characters": false, "filters": false})
	_dump("gc", {"characters": false, "filters": false, "fov_gc": true})
	print("V done")
	quit()
