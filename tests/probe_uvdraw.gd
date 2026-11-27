extends SceneTree
## UV wireframe of chosen surfaces of obm1a00 drawn into an image the size of their texture. The
## islands show at a glance whether the surface uses sub-rects of the atlas or repeats the whole
## atlas across itself.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const OUT := "/home/user/workspace/frames/texdump/"
const TARGETS := [0, 2, 14]


func _initialize() -> void:
	_go()


func _line(img: Image, a: Vector2, b: Vector2, c: Color) -> void:
	var n := 96
	for k in n + 1:
		var p: Vector2 = a.lerp(b, float(k) / float(n))
		var x: int = clampi(int(p.x), 0, img.get_width() - 1)
		var y: int = clampi(int(p.y), 0, img.get_height() - 1)
		img.set_pixel(x, y, c)


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "sound": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var body: MeshInstance3D = null
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		if String(n.get_parent().name) == "obm1a00":
			body = n
	if body == null:
		print("W no body")
		quit()
		return
	var mc: Mesh = body.mesh
	for si in TARGETS:
		if si >= mc.get_surface_count():
			continue
		var arr: Array = mc.surface_get_arrays(si)
		var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var img := Image.create(512, 512, false, Image.FORMAT_RGB8)
		img.fill(Color(0.05, 0.05, 0.08))
		var cols := [Color(1, 0.3, 0.3), Color(0.3, 1, 0.3), Color(0.4, 0.6, 1),
				Color(1, 1, 0.3), Color(1, 0.5, 1), Color(0.3, 1, 1)]
		var t := 0
		while t + 2 < idx.size():
			var a: Vector2 = uvs[idx[t]] * 512.0
			var b: Vector2 = uvs[idx[t + 1]] * 512.0
			var c: Vector2 = uvs[idx[t + 2]] * 512.0
			@warning_ignore("integer_division")
			var col: Color = cols[(t / 3) % cols.size()]
			_line(img, a, b, col)
			_line(img, b, c, col)
			_line(img, c, a, col)
			t += 3
		img.save_png(OUT + "uv_s%d.png" % si)
		var bot := 0
		for uv in uvs:
			if uv.y > 0.99:
				bot += 1
		@warning_ignore("integer_division")
		print("W s%d tris=%d uvs=%d at_v1=%d" % [si, idx.size() / 3, uvs.size(), bot])
	quit()
