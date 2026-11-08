extends SceneTree
## Where the character nodes are right after the build, before any frame is processed, and who
## moved them: prints the node's own transform, its parent chain, and the root-motion track's first
## key so the two can be compared.
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var anch: Dictionary = EI.event_anchors("r100s03")
	var sub := {"characters": true, "face_morphs": true, "hair": true, "coat": true,
			"filters": false, "lit_fallback": true, "sound": true, "fov_gc": false,
			"hair_gravity": 1.0, "holster": false, "weapon": true, "anchors": anch}
	var ev: Dictionary = imp.build_event_scene(EVD, sub)
	var rn: Node3D = ev["root"]
	for nm in ["pl0000", "em1000"]:
		var n: Node3D = rn.find_child(nm, true, false)
		if n == null:
			print("D no ", nm)
			continue
		print("D %s local=%s parent=%s parent_local=%s" % [nm, n.transform.origin,
				n.get_parent().name, (n.get_parent() as Node3D).position if n.get_parent() is Node3D else Vector3.ZERO])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	var a: Animation = ap.get_animation("cuts")
	print("D anims=", ap.get_animation_list())
	for i in a.get_track_count():
		var pth := a.track_get_path(i)
		if String(pth).contains("pl0000") and a.track_get_type(i) == Animation.TYPE_POSITION_3D:
			print("D pos_track ", pth, " keys=", a.track_get_key_count(i),
					" k0=", a.track_get_key_value(i, 0))
	root.add_child(rn)
	for nm in ["pl0000", "em1000"]:
		var n: Node3D = rn.find_child(nm, true, false)
		print("D in-tree %s global=%s" % [nm, n.global_position])
	quit()
