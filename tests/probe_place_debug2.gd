extends SceneTree
## After the build root enters the tree the character's global position reads zero while its own
## transform is right; this walks the parent chain to find who cancels it.
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var sub := {"characters": true, "face_morphs": true, "hair": true, "coat": true,
			"filters": false, "lit_fallback": true, "sound": true, "fov_gc": false,
			"hair_gravity": 1.0, "holster": false, "weapon": true,
			"anchors": EI.event_anchors("r100s03")}
	var ev: Dictionary = imp.build_event_scene(EVD, sub)
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var n: Node3D = rn.find_child("pl0000", true, false)
	print("D pl local=", n.position, " global=", n.global_position, " top_level=", n.top_level)
	var p: Node = n
	while p != null:
		if p is Node3D:
			print("D chain %s pos=%s top=%s" % [p.name, (p as Node3D).position, (p as Node3D).top_level])
		p = p.get_parent()
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	print("D ap root_node=", ap.root_node, " active=", ap.active, " autoplay=", ap.autoplay)
	quit()
