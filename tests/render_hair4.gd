extends SceneTree
## Leon's fringe on cut 4 at three gravity pulls, camera close on the head.

const RL = preload("res://re4/Re4Light.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "/home/user/workspace/frames/hair/"

func _initialize() -> void:
	_go()

func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(900, 600)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	for i in 4:
		await process_frame
	var cd: Dictionary = imp.read_cuts(EVD)
	var cuts: Array = cd.get("cuts", [])
	print("HR cuts=%d" % cuts.size())
	var t4 := 0.0
	if cuts.size() > 4:
		var c: Dictionary = cuts[4]
		t4 = float(int(c["start"])) / 29.97
		print("HR cut4 frame=%d start=%.3f len=%.2f" % [int(c["start"]), t4, float(int(c["frames"])) / 29.97])
	var holder: Node = rn.find_child("Characters", true, false)
	var leon: Node3D = holder.get_node_or_null("pl0000")
	var sk: Skeleton3D = leon.find_child("Skeleton3D", true, false)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 32.0
	cam.current = true
	var hairs: Array = []
	for n in rn.find_children("*", "", true, false):
		var sc = n.get_script()
		if sc != null and String(sc.resource_path).find("Re4Hair") >= 0:
			hairs.append(n)
	print("HR hair nodes=%d" % hairs.size())
	for gv in [1.0, 0.6, 0.3]:
		for h in hairs:
			h.set("gravity_scale", gv)
		ap.seek(t4 + 0.5, true)
		for i in 12:
			await process_frame
		var b0: Vector3 = sk.global_transform * sk.get_bone_pose_position(0)
		var head: Vector3 = b0 + Vector3(0, 1.62, 0)
		cam.look_at_from_position(head + Vector3(0.55, 0.05, 0.75), head + Vector3(0, 0.02, 0), Vector3.UP)
		for i in 3:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(OUT + "hair_g%.1f.png" % gv)
		print("SHOT hair_g%.1f t=%.2f" % [gv, t4 + 0.5])
	quit()
