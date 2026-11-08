extends SceneTree
## Cut 7 (start 20.554 s) with the room: saved frames plus where each character sits against the
## camera's forward axis, so a missing Leon is a number and not a guess.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/cut7/"
const FPS := 29.97


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.size = Vector2i(960, 540)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true,
			"empty_grey": true, "script_models": false, "lights": true, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var holder: Node = rn.find_child("Characters", true, false)
	ap.play("cuts")
	ap.pause()
	var rc: Dictionary = imp.read_cuts(EVD)
	var cuts: Array = rc["cuts"]
	if cuts.size() < 9:
		print("K no cuts (%d)" % cuts.size())
		quit()
		return
	for i in [6, 7, 8]:
		var c: Dictionary = cuts[i]
		var t0: float = float(c["start"])
		for k in [0.5, 1.5]:
			var t: float = (t0 + k * FPS) / FPS
			ap.seek(t, true)
			await process_frame
			await process_frame
			var cp: Vector3 = cam.global_position
			var fwd: Vector3 = -cam.global_transform.basis.z
			var line := "K cut=%d t=%.2f cam=%s fwd=%s" % [i, t, str(cp), str(fwd)]
			for nm in ["pl0000", "em1000"]:
				var n: Node3D = holder.get_node_or_null(nm)
				if n == null:
					line += " %s=null" % nm
					continue
				var p: Vector3 = n.global_position
				var v: Vector3 = p - cp
				line += " %s d=%.2f ang=%.1f vis=%s" % [nm, v.length(),
						rad_to_deg(fwd.angle_to(v.normalized())), str(n.is_visible_in_tree())]
			print(line)
			if i == 6:
				await RenderingServer.frame_post_draw
				var img: Image = root.get_texture().get_image()
				img.save_png(OUT + "c7_%04d.png" % int(t * FPS))
	print("K done")
	quit()
