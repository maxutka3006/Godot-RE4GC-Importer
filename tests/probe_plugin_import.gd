extends SceneTree
## Does an import through the plugin's own code path put the characters where the validated 5 s
## render has them? Builds with exactly the opts plugin.gd:291-300 assembles (anchors included) and
## prints where pl0000 and em1000 land, plus the camera distance at 2.00 s.
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var anch: Dictionary = EI.event_anchors("r100s03")
	print("P anchors=", anch)
	var sub := {"characters": true, "face_morphs": true, "hair": true, "coat": true,
			"filters": false, "lit_fallback": true, "sound": true, "fov_gc": false,
			"hair_gravity": 1.0, "holster": false, "weapon": true, "anchors": anch}
	var ev: Dictionary = imp.build_event_scene(EVD, sub)
	print("P ok=", ev.get("ok", false))
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	for nm in ["pl0000", "em1000"]:
		var n: Node3D = rn.find_child(nm, true, false)
		if n == null:
			print("P NO NODE ", nm)
			continue
		print("P %s pos=%s rot_deg=%s" % [nm, n.global_position,
				Vector3(rad_to_deg(n.global_rotation.x), rad_to_deg(n.global_rotation.y),
				rad_to_deg(n.global_rotation.z))])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	for i in 3:
		await process_frame
	ap.seek(2.0, true)
	await process_frame
	var cam: Camera3D = rn.find_child("Camera3D", true, false)
	var pl: Node3D = rn.find_child("pl0000", true, false)
	print("P t=2.00 cam=%s pl=%s dist=%.2f behind=%s" % [cam.global_position,
			pl.global_position, cam.global_position.distance_to(pl.global_position),
			cam.is_position_behind(pl.global_position)])
	quit()
