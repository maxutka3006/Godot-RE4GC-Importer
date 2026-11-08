extends SceneTree
## The rule the anchors would have to follow if they were derived instead of tabulated: where the
## cut camera stands relative to the player at the start of each cut. The first cut is described as
## a floor-level shot 0.6 m from the player, composed around his feet, so at t=0 the camera should
## be that close to Leon's root and below his waist.
const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(320, 180)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var anchors := {
		"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3.ZERO},
		"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"anchors": anchors})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var leon: Node3D = rn.find_child("pl0000", true, false)
	ap.play("cuts")
	ap.pause()
	for t in [0.0, 0.5, 2.0, 4.84]:
		ap.seek(t, true)
		for i in 6:
			await process_frame
		var c: Vector3 = cam.global_position
		var l: Vector3 = leon.global_position
		var d: Vector3 = l - c
		var flat := Vector2(d.x, d.z).length()
		print("T t=", t, " cam=", c, " leon=", l, " dist=", d.length(),
				" flat=", flat, " dy=", d.y)
	quit()
