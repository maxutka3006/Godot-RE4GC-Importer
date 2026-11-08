extends SceneTree
## What the ss folder's item models look like to the mesh parser: every BIN under Item and Cmn.
const MB = preload("res://re4/MeshBuilder.gd")

func _initialize() -> void:
	for dir in ["/home/user/workspace/ss/ss/Item", "/home/user/workspace/ss/ss/Cmn"]:
		var names: Array = []
		var fa := DirAccess.open(dir)
		if fa == null:
			print("I no dir %s" % dir)
			continue
		var ok := 0
		var bad: Array = []
		var tris := 0
		for f in fa.get_files():
			if not f.ends_with(".bin"):
				continue
			var d: PackedByteArray = FileAccess.get_file_as_bytes(dir + "/" + f)
			var m: Dictionary = MB.parse(d)
			if not m.get("ok", false):
				bad.append(f)
				continue
			ok += 1
			tris += MB.triangle_count(m)
			if names.size() < 6:
				names.append("%s p=%d t=%d" % [f.get_basename(), (m.parts as Array).size(), MB.triangle_count(m)])
		print("I %s bin=%d ok=%d bad=%d tris=%d | %s" % [dir.get_file(), ok + bad.size(), ok, bad.size(), tris, ", ".join(names)])
		if not bad.is_empty():
			print("I   bad: %s" % ", ".join(bad.slice(0, 8)))
	print("I done")
	quit()
