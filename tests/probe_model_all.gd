extends SceneTree
## The "every model in the archive" path, called through the plugin's own static function, not a
## copy of it. Every model now asks for its own palette by record number (plugin.palette_data),
## the way the game pairs PL_ARC_PTR(arc, N) with PL_ARC_PTR(arc, M) — no shared first TPL.
const P = preload("res://re4/RE4BinaryParser.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const PL = preload("res://addons/re4_importer/plugin.gd")

const FILES := [
	"/home/user/workspace/re4data/em/em10.drs",
	"/home/user/workspace/re4data/em/pl00.drs",
]
const OUT := "/home/user/workspace/frames/modelall/"


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for f in FILES:
		var c: Dictionary = P.open_container(f)
		if not c.get("ok", false):
			print("A %s unreadable %s" % [f.get_file(), c.get("error", "")])
			continue
		var bins: Array = []
		for e in c.entries:
			if e.tag == "BIN":
				var m: Dictionary = MB.parse(e.data)
				if m.get("ok", false):
					bins.append({"index": int(e.index), "data": e.data})
		var stem: String = f.get_file().get_basename()
		var t0 := Time.get_ticks_msec()
		var r: Dictionary = PL.build_all_models(bins, c.entries, stem, true)
		var ms: int = Time.get_ticks_msec() - t0
		if not r.get("ok", false):
			print("A %s no scene" % stem)
			continue
		var root: Node3D = r["root"]
		var kids: int = root.get_child_count()
		var meshes := 0
		var tris := 0
		var textured := 0
		for k in root.get_children():
			if k is MeshInstance3D and (k as MeshInstance3D).mesh != null:
				meshes += 1
				@warning_ignore("integer_division")
				tris += (k as MeshInstance3D).mesh.get_faces().size() / 3
				if (k as MeshInstance3D).mesh.get_surface_count() > 0:
					var mat = (k as MeshInstance3D).mesh.surface_get_material(0)
					if mat != null and mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null:
						textured += 1
		print("A %s bins=%d placed=%d children=%d meshes=%d tris=%d build_ms=%d paired=%d textured=%d" % [
				stem, bins.size(), int(r["models"]), kids, meshes, tris, ms, int(r["paired"]), textured])
		# what each model got, so the pairing can be checked against the game's own numbers
		for e in c.entries:
			if e.tag != "BIN":
				continue
			var idx := int(e.index)
			var pi: int = PL.palette_index(c.entries, stem, idx)
			print("P %s bin=%d tpl=%d %s" % [stem, idx, pi, "ok" if pi >= 0 else "none"])
		var stack: Array = [root]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			for ch in n.get_children():
				ch.owner = root
				stack.append(ch)
		var ps := PackedScene.new()
		var perr: int = ps.pack(root)
		var path: String = OUT + stem + "_all.tscn"
		var serr: int = ResourceSaver.save(ps, path) if perr == OK else perr
		var back := ResourceLoader.load(path) if serr == OK else null
		var back_kids: int = 0
		if back != null and back is PackedScene:
			var inst = (back as PackedScene).instantiate()
			back_kids = inst.get_child_count()
			inst.free()
		print("A %s pack=%d save=%d reload_children=%d" % [stem, perr, serr, back_kids])
		root.free()
	quit()
