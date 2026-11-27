extends SceneTree
## The sheet behind surface 14 of obm1a00 — the cabin panel the reader marked — and its UV islands
## drawn onto that sheet. Also scores several readings of the texcoord array by how compact the
## triangles land, so a wrong base or scale shows up as a number instead of a guess.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const OUT := "/home/user/workspace/frames/texdump/"


func _initialize() -> void:
	_go()


func _go() -> void:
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
		print("S no body")
		quit()
		return
	var mc: Mesh = body.mesh
	print("S surfaces=", mc.get_surface_count())
	var datas := {}
	for si in [2, 13, 14]:
		var m: Material = mc.surface_get_material(si)
		var tex: Texture2D = null
		if m is BaseMaterial3D:
			tex = (m as BaseMaterial3D).albedo_texture
		if tex == null:
			print("S s%d no tex" % si)
			continue
		var img: Image = tex.get_image()
		datas[si] = img.get_data()
		var sum := 0
		var d: PackedByteArray = datas[si]
		for i in range(0, d.size(), 4096):
			sum = (sum * 31 + int(d[i])) % 1000003
		print("S s%d tex=%dx%d bytes=%d sum=%d" % [si, img.get_width(), img.get_height(), d.size(), sum])
		img.save_png(OUT + "s%d_tex.png" % si)
	if datas.has(2) and datas.has(14):
		print("S s2==s14 ", datas[2] == datas[14])

	var arr: Array = mc.surface_get_arrays(14)
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var m14: Material = mc.surface_get_material(14)
	var tex14: Texture2D = (m14 as BaseMaterial3D).albedo_texture if m14 is BaseMaterial3D else null
	if tex14 != null:
		var over: Image = tex14.get_image().duplicate()
		over.convert(Image.FORMAT_RGBA8)
		var w := over.get_width()
		var h := over.get_height()
		var t := 0
		var big := 0
		while t + 2 < idx.size():
			var p := [uvs[idx[t]], uvs[idx[t + 1]], uvs[idx[t + 2]]]
			var ar: float = absf((p[1] - p[0]).cross(p[2] - p[0])) * 0.5
			if ar > 0.02:
				big += 1
			for e in 3:
				var a: Vector2 = p[e]
				var b: Vector2 = p[(e + 1) % 3]
				_line(over, Vector2i(int(a.x * w), int((1.0 - a.y) * h)),
						Vector2i(int(b.x * w), int((1.0 - b.y) * h)), Color(1, 0, 1, 1))
			t += 3
		over.save_png(OUT + "s14_uvover.png")
		@warning_ignore("integer_division")
		print("S s14 tris=%d big=%d" % [t / 3, big])

	for mode in ["as_is", "swap", "div16", "div1024", "half"]:
		var areas: Array = []
		var t2 := 0
		while t2 + 2 < idx.size():
			var a2: Vector2 = uvs[idx[t2]]
			var b2: Vector2 = uvs[idx[t2 + 1]]
			var c2: Vector2 = uvs[idx[t2 + 2]]
			if mode == "swap":
				a2 = Vector2(a2.y, a2.x)
				b2 = Vector2(b2.y, b2.x)
				c2 = Vector2(c2.y, c2.x)
			elif mode == "div16":
				a2 *= 0.0625
				b2 *= 0.0625
				c2 *= 0.0625
			elif mode == "div1024":
				a2 *= 0.25
				b2 *= 0.25
				c2 *= 0.25
			elif mode == "half":
				a2 *= 0.5
				b2 *= 0.5
				c2 *= 0.5
			areas.append(absf((b2 - a2).cross(c2 - a2)) * 0.5)
			t2 += 3
		areas.sort()
		@warning_ignore("integer_division")
		var med: float = areas[areas.size() / 2] if areas.size() > 0 else 0.0
		print("S s14 %s median=%.5f max=%.4f" % [mode, med, areas[areas.size() - 1] if areas.size() > 0 else 0.0])
	quit()


func _line(img: Image, a: Vector2i, b: Vector2i, col: Color) -> void:
	var dx: int = absi(b.x - a.x)
	var dy: int = -absi(b.y - a.y)
	var sx: int = 1 if a.x < b.x else -1
	var sy: int = 1 if a.y < b.y else -1
	var err: int = dx + dy
	var p := a
	var guard := 0
	while guard < 4096:
		guard += 1
		if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
			img.set_pixel(p.x, p.y, col)
		if p == b:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy
			p.x += sx
		if e2 <= dx:
			err += dx
			p.y += sy
