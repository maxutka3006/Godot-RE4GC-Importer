extends SceneTree
## What the user sees when the imported scene opens: build through the plugin's code path, save it
## the way the plugin does, then load the file back and read the positions without seeking.
const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const OUT := "res://imported/_probe/r100s03_cuts.tscn"


func _initialize() -> void:
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var sub := {"characters": true, "face_morphs": true, "hair": true, "coat": true,
			"filters": false, "lit_fallback": true, "sound": true, "fov_gc": false,
			"hair_gravity": 1.0, "holster": false, "weapon": false,
			"anchors": EI.event_anchors("r100s03")}
	var ev: Dictionary = imp.build_event_scene(EVD, sub)
	var root: Node3D = ev["root"]
	var ap: AnimationPlayer = root.find_child("AnimationPlayer", true, false)
	if ap != null:
		ap.autoplay = "cuts"
		if ap.has_animation("cuts"):
			ap.current_animation = "cuts"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://imported/_probe"))
	var ps := PackedScene.new()
	print("D pack=", ps.pack(root))
	print("D save=", ResourceSaver.save(ps, OUT))
	root.free()

	var back: Node = load(OUT).instantiate()
	root.add_child(back)
	for i in 2:
		await process_frame
	for nm in ["pl0000", "em1000", "Camera3D"]:
		var n: Node3D = back.find_child(nm, true, false)
		if n == null:
			print("D no ", nm)
			continue
		print("D loaded %s local=%s global=%s" % [nm, n.position, n.global_position])
	quit()
