extends SceneTree
## What the camera actually holds at each cut: the importer's per-cut method track, sampled.

const EI = preload("res://re4/EvdImporter.gd")
const FLT = preload("res://re4/Re4Filter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const FPS := 29.97


func _initialize() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": false, "filters": true})
	print("D keys=%s" % str(ev.keys()))
	print("D errors=%s" % str(ev.get("errors", [])))
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var r: Dictionary = imp.read_cuts(EVD)
	var cuts: Array = r.get("cuts", [])
	print("D cuts=%d" % cuts.size())
	ap.play("cuts")
	for ci in [0, 8, 10, 14, 16]:
		var st: int = int((cuts[ci] as Dictionary).get("start", 0))
		ap.seek((float(st) + 3.0) / FPS, true)
		await process_frame
		var a: CameraAttributesPractical = cam.attributes
		print("D cut %d t=%.2f near=%s d_near=%.2f far=%s d_far=%.2f amt=%.3f" % [ci,
				(float(st) + 3.0) / FPS, str(a.dof_blur_near_enabled), a.dof_blur_near_distance,
				str(a.dof_blur_far_enabled), a.dof_blur_far_distance, a.dof_blur_amount])
	quit()
