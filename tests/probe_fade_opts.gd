extends SceneTree
## Why the Fade checkbox built nothing: the plugin hands the importer a whitelist dict, and the
## fade keys were not in it, so _build_fade read false and returned before making a node.
## This builds the same event twice - once the way the plugin does it today, once with the keys
## handed over - and prints what the scene root ends up with.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	for tag in ["as_the_plugin_did", "with_the_keys"]:
		var imp = EI.new()
		var opts := {"characters": false, "camera": true, "sound": false, "split_cuts": false}
		if tag == "with_the_keys":
			opts["fade_in"] = true
			opts["fade_in_start"] = 4.0
			opts["fade_time"] = 2.0
		var res: Dictionary = imp.build_event_scene(EVD, opts)
		var root: Node = res.get("root", null)
		if root == null:
			print("F tag=%s ok=false" % tag)
			continue
		var names: Array = []
		var player: AnimationPlayer = null
		for c in root.get_children():
			names.append(String(c.name))
			if c is AnimationPlayer:
				player = c
		var tracks := 0
		var fade_track := false
		var fade_keys := 0
		if player != null:
			var a: Animation = player.get_animation("cuts")
			if a != null:
				tracks = a.get_track_count()
				for t in tracks:
					if String(a.track_get_path(t)).contains("FadeRect"):
						fade_track = true
						fade_keys = a.track_get_key_count(t)
		print("F tag=%s fade_node=%s tracks=%d fade_track=%s keys=%d children=%s" % [
				tag, str(root.has_node("Fade")), tracks, str(fade_track), fade_keys, str(names)])
		root.free()
	quit()
