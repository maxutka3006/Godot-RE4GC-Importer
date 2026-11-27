extends SceneTree
## Which heads exist in the r100s03 event scene and when each one is on screen. The first cut may
## belong to the Ganado alone, so a head shot has to seek into a cut where the player is drawn.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	await _run()


func _run() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false})
	if not ev.get("ok", false):
		print("V fail %s" % String(ev.get("error", "")))
		quit()
		return
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.speed_scale = 0.0
	ap.play("cuts")
	print("V len=%.3f" % ap.current_animation_length)
	var heads: Array = []
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if String(mi.name) == "head":
			heads.append(mi)
	print("V heads=%d" % heads.size())
	var t := 0.0
	while t <= ap.current_animation_length + 0.01:
		ap.seek(t, true)
		await process_frame
		var parts: Array = []
		for mi in heads:
			var who := "?"
			var p: Node = mi
			while p != null:
				if String(p.name).begins_with("pl") or String(p.name).begins_with("em"):
					who = String(p.name)
					break
				p = p.get_parent()
			var g: Vector3 = mi.global_position
			parts.append("%s:%s(%.1f,%.1f,%.1f)" % [who, "on" if mi.is_visible_in_tree() else "off",
					g.x, g.y, g.z])
		print("V t=%5.1f %s" % [t, " ".join(parts)])
		t += 2.0
	quit()
