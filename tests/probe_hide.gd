extends SceneTree
## One screenshot per hidden mesh, to find the plate over Leon's crown.

const VARIANTS := [["all", ""], ["no_costume", "costume"], ["no_ev0003", "ev0003"],
		["no_ev000e", "ev000e"], ["no_ev0001", "ev0001"]]


func _initialize() -> void:
	for v in VARIANTS:
		var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
		var sc: Node = ps.instantiate()
		root.add_child(sc)
		var pl: AnimationPlayer = sc.find_child("AnimationPlayer", true, false)
		pl.play("cuts")
		pl.seek(3.6, true)
		await process_frame
		await process_frame
		if String(v[1]) != "":
			var mi: MeshInstance3D = sc.find_child(String(v[1]), true, false)
			if mi != null:
				mi.visible = false
		await RenderingServer.frame_post_draw
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_png("res://../frames/v_%s.png" % String(v[0]))
		print("SHOT %s" % String(v[0]))
		sc.queue_free()
		await process_frame
	quit(0)
