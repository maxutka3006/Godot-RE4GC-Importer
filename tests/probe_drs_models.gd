extends SceneTree
## Every BIN a character archive carries, parsed the way the plugin parses it for the model list:
## parts, triangles, and whether it is a rigged body (Parts records) or a loose mesh.
const P = preload("res://re4/RE4BinaryParser.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const FILES := [
	"/home/user/workspace/re4data/em/em10.drs",
	"/home/user/workspace/re4data/em/pl00.drs",
]


func _initialize() -> void:
	for f in FILES:
		var c: Dictionary = P.open_container(f)
		if not c.get("ok", false):
			print("D %s fail %s" % [f.get_file(), c.get("error", "")])
			continue
		var ents: Array = c["entries"]
		var bins := 0
		var ok_models := 0
		var bad := 0
		print("D %s entries=%d" % [f.get_file(), ents.size()])
		for e in ents:
			var d: PackedByteArray = e.data
			if String(e.tag) == "BIN":
				bins += 1
				var m: Dictionary = MB.parse(d)
				if m.get("ok", false):
					ok_models += 1
					print("D   BIN %3d size=%6d parts=%3d tris=%5d bones=%3d" % [int(e.index),
							d.size(), (m.parts as Array).size(), MB.triangle_count(m),
							int(m.get("bone_count", 0))])
				else:
					bad += 1
					print("D   BIN %3d size=%6d unreadable: %s" % [int(e.index), d.size(),
							String(m.get("error", ""))])
			elif String(e.tag) == "FCV":
				pass
		# tag census
		var tags := {}
		for e in ents:
			var t := String(e.tag)
			tags[t] = int(tags.get(t, 0)) + 1
		print("D %s bins=%d models=%d unreadable=%d fcv=%d tags=%s" % [f.get_file(), bins,
				ok_models, bad, int(tags.get("FCV", 0)), str(tags)])
	quit()
