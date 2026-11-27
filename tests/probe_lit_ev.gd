extends SceneTree
## What the event scene actually holds: every character node with its visibility and place, and
## the room attached the way the plugin now attaches it (lights on). Two frames come out, so the
## difference the LIT records make is visible instead of argued about.
const RL = preload("res://re4/Re4Light.gd")
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"
const ROOM := "/home/user/workspace/re4data/St1/r100.das"
const OUT := "/home/user/workspace/frames/litev/"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var world := Node3D.new()
	root.add_child(world)
	RL.add(world)
	var imp = EI.new()
	var anchors := {
		"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
		"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"anchors": anchors})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var stage: Dictionary = SL.load_stage(ROOM)
	var rr: Dictionary = RS.build(stage, {"build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": false, "lights": true, "light_shadows": false, "fog": false,
			"etc": false, "collision": false, "block": -1})
	rn.add_child(rr["root"])
	var lights := 0
	for n in rr["root"].find_children("*", "Light3D", true, false):
		lights += 1
	print("L room lights=%d room=%s" % [lights, rr["root"].name])
	var holder: Node = rn.find_child("Characters", true, false)
	print("L characters node=%s children=%d" % [holder != null, holder.get_child_count() if holder else -1])
	if holder != null:
		for c in holder.get_children():
			var meshes := 0
			var hidden := 0
			for m in c.find_children("*", "MeshInstance3D", true, false):
				meshes += 1
				if not (m as MeshInstance3D).is_visible_in_tree():
					hidden += 1
			var n3 := c as Node3D
			print("C %-10s vis=%-5s meshes=%d hidden=%d pos=%s" % [String(c.name),
					str(n3.visible if n3 else false), meshes, hidden,
					str(n3.global_position.snapped(Vector3(0.01, 0.01, 0.01))) if n3 else "?"])
	var ap: AnimationPlayer = rn.find_child("AnimationPlayer", true, false)
	ap.play("cuts")
	ap.pause()
	for i in 4:
		await process_frame
	for t in [2.0, 4.97]:
		ap.seek(t, true)
		for i in 25:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var f := "%s%.2f.png" % [OUT, t]
		img.save_png(f)
		# mean brightness of the whole frame, and of the middle band where the characters stand
		var sum := 0.0
		var mid := 0.0
		var w := img.get_width()
		var h := img.get_height()
		for y in range(0, h, 3):
			for x in range(0, w, 3):
				var c := img.get_pixel(x, y)
				var v := (c.r + c.g + c.b) / 3.0
				sum += v
				@warning_ignore("integer_division")
				if y > h / 4 and y < h * 3 / 4:
					mid += v
		@warning_ignore("integer_division")
		var n := float((w + 2) / 3) * float((h + 2) / 3)
		print("F t=%.2f mean=%.1f" % [t, sum / n * 255.0])
	quit()
