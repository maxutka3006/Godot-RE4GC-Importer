extends SceneTree
## Texture size and UV span of every surface of the car meshes in r120s00. A pattern that reads far
## larger than in the game means the UVs span a fraction of the tile, so the numbers say whether the
## scale is off or the tile is different.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"
const OUT := "/home/user/workspace/frames/texdump/"


func _initialize() -> void:
	_go()


func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "sound": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var meshes: Array = []
	_collect(rn, meshes)
	var seen := {}
	for mi in meshes:
		var nm := String(mi.get_parent().name) if mi.get_parent() != null else String(mi.name)
		if not nm.begins_with("obm"):
			continue
		var mc: Mesh = mi.mesh
		if mc == null:
			continue
		for si in mc.get_surface_count():
			var mat = mc.surface_get_material(si)
			var tex: Texture2D = null
			if mat is BaseMaterial3D:
				tex = (mat as BaseMaterial3D).albedo_texture
			var arr: Array = mc.surface_get_arrays(si)
			var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var u0 := 1e9
			var u1 := -1e9
			var v0 := 1e9
			var v1 := -1e9
			for uv in uvs:
				u0 = minf(u0, uv.x)
				u1 = maxf(u1, uv.x)
				v0 = minf(v0, uv.y)
				v1 = maxf(v1, uv.y)
			var ts := "-"
			var fn := ""
			if tex != null:
				ts = "%dx%d" % [tex.get_width(), tex.get_height()]
				fn = "%s_s%d_%s.png" % [nm, si, ts]
			print("U %s s%d tex=%s uv=(%.3f..%.3f, %.3f..%.3f) n=%d" %
					[nm, si, ts, u0, u1, v0, v1, uvs.size()])
			if tex != null:
				var key: int = tex.get_rid().get_id()
				if not seen.has(key):
					seen[key] = true
					var img: Image = tex.get_image()
					if img != null:
						img.save_png(OUT + fn)
						print("U dump %s" % fn)
	print("U dumped=", seen.size())
	quit()
