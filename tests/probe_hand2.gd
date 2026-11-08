extends SceneTree
const Parser := preload("res://re4/RE4BinaryParser.gd")
const MB := preload("res://re4/MeshBuilder.gd")
const TP := preload("res://re4/TplTexture.gd")
const EXT := preload("res://re4/ExternalBins.gd")

func _initialize() -> void:
	var ext = EXT.new("res://../re4data/Evd/r100s03.evd")
	var parts: Array = EXT.parts_of("pl00")
	print("roles=", parts.map(func(p): return "%s:%d/%d" % [p["role"], p["bin"], p["tpl"]]))
	for at in parts:
		if String(at["role"]) != "right hand":
			continue
		var b: PackedByteArray = ext.read_entry(String(at["archive"]), int(at["bin"]))
		var pm: Dictionary = MB.parse(b)
		print("hand ok=%s parts=%d vtx=%d ntex=%d" % [str(pm.get("ok")), (pm.get("parts", []) as Array).size(), int(pm.get("n_vtx", -1)), int(pm.get("n_tex", -1))])
		var pal: Array = TP.palette_textures(ext.read_entry(String(at["archive"]), int(at["tpl"])))
		print("palette n=", pal.size())
		for i in mini(pal.size(), 8):
			var t = pal[i]
			if t is Texture2D:
				print("  tex[%d] %dx%d has_alpha=%s" % [i, t.get_width(), t.get_height(), str(t.get_image().detect_alpha() != Image.ALPHA_NONE) if t.get_image() else "?"])
			else:
				print("  tex[%d] null" % i)
		for p in pm.get("parts", []):
			print("  part tex_id=%d flags=%d vtx=%d" % [int(p.get("tex_id", -1)), int(p.get("flags", 0)), int(p.get("n_vtx", -1))])
	quit()
