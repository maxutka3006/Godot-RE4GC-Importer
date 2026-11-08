extends SceneTree
## Every entry of pl00.drs / em10.drs: index, name, size and whether it is a BIN or a TPL.

const EXT := preload("res://re4/ExternalBins.gd")
const MB := preload("res://re4/MeshBuilder.gd")
const TP := preload("res://re4/TplTexture.gd")


func _initialize() -> void:
	var ext = EXT.new("res://../re4data/Evd")
	for arch in ["em/pl00.drs", "em/em10.drs"]:
		var ents: Array = ext.archive(arch)
		print("== %s entries=%d" % [arch, ents.size()])
		for i in ents.size():
			var e: Dictionary = ents[i]
			var d: PackedByteArray = e.get("data", PackedByteArray())
			var line := "%2d %-14s %7d" % [i, String(e.get("name", "?")), d.size()]
			var m: Dictionary = MB.parse(d)
			if m.get("ok", false):
				line += " BIN parts=%d vtx=%d ntex=%d" % [(m.parts as Array).size(), (m.vtx as PackedInt32Array).size() / 4, int(m.get("n_tex", 0))]
			else:
				var t: Array = TP.palette_textures(d)
				if not t.is_empty():
					line += " TPL n=%d" % t.size()
			print(line)
