extends SceneTree
## Ganado on cuts 3 and 5 (1-based) at +1 s and +2 s from the cut's own start.

const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/gan/"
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
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	var cd: Dictionary = imp.read_cuts(EVD)
	var cuts: Array = cd.get("cuts", [])
	print("G cuts=%d total=%.3f" % [cuts.size(), float(cd.get("total_frames", 0)) / FPS])
	var holder: Node = rn.find_child("Characters", true, false)
	for ci in [2, 4]:
		var c: Dictionary = cuts[ci]
		var st := float(int(c["start"])) / FPS
		var ln := float(int(c["frames"])) / FPS
		var anim: Animation = ap.get_animation("cut%d" % ci)
		var etracks := 0
		if anim != null:
			for tr in anim.get_track_count():
				if String(anim.track_get_path(tr)).find("em1000") >= 0:
					etracks += 1
		print("G cut%d start=%.3f len=%.2f em_tracks=%d" % [ci + 1, st, ln, etracks])
		for off in [1.0, 2.0]:
			ap.seek(st + off, true)
			for i in 10:
				await process_frame
			var line := "G cut%d +%.1fs t=%.2f" % [ci + 1, off, st + off]
			for nm in ["pl0000", "em1000"]:
				var n: Node3D = holder.get_node_or_null(nm)
				if n == null:
					line += " %s=missing" % nm
					continue
				var sk: Skeleton3D = n.find_child("Skeleton3D", true, false)
				var b0 := Vector3.ZERO
				if sk != null:
					b0 = sk.global_transform * sk.get_bone_pose_position(0)
				line += " %s vis=%s b0=(%.2f,%.2f,%.2f)" % [nm, str(n.visible), b0.x, b0.y, b0.z]
			print(line)
			var img := root.get_viewport().get_texture().get_image()
			img.save_png(OUT + "cut%d_p%.0f.png" % [ci + 1, off])
	quit()
