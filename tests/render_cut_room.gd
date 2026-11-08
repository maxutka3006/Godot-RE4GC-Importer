extends SceneTree
## The first cut of r100s03 in its own room: the event scene built with the room's anchors for the
## two models the event never places, put on top of r100's geometry, five seconds at 30 fps.

const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")

const DAS := "/home/user/workspace/re4data/St1/r100.das"
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/cut/"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(640, 360)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)

	var st: Dictionary = SL.load_stage(DAS, {})
	var res: Dictionary = RS.build(st, {"textures": true, "empty_grey": false, "lights": true})
	world.add_child(res["root"])
	var s: Dictionary = res["stats"]
	print("ROOM placed=%d tris=%d untex=%d" % [int(s["placed"]), int(s["triangles"]),
			int(s["untextured"])])

	var imp = EI.new()
	# r100.cpp:866-881 places the two *after* the cutscene (the while-loop waits for the event to
	# end first), so that spot is not where they stand while it runs. The first cut is a floor-level
	# shot 0.6 m from the player and its own target is the player's feet, so the cut target is the
	# place the cut is composed around: Leon stands there, facing the lens. The Ganado keeps the
	# room's own em position, which the same block sets for the scene that follows.
	var anchors := {
		"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
		"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "anchors": anchors})
	if not ev.get("ok", false):
		print("ERR %s" % ev.get("error", ""))
		quit()
		return
	var root_node: Node3D = ev["root"]
	world.add_child(root_node)
	var info: Dictionary = ev["info"]
	print("EV chars=%d cuts=%d sec=%.2f" % [int(info["characters"]), int(info["cuts"]),
			float(info["seconds"])])
	var pl: AnimationPlayer = ev["player"]
	var cam: Camera3D = root_node.get_node_or_null("Camera3D")
	if cam == null:
		print("ERR no camera")
		quit()
		return
	cam.current = true
	pl.play("cuts")

	DirAccess.make_dir_recursive_absolute(OUT)
	var fps := 30.0
	var n := 150
	for i in n:
		pl.seek(float(i) / fps, true)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png(OUT + "f%04d.png" % i)
		if i % 30 == 0:
			print("F %03d cam=(%.1f,%.1f,%.1f)" % [i, cam.global_position.x,
					cam.global_position.y, cam.global_position.z])
	print("DONE %d" % n)
	quit()
