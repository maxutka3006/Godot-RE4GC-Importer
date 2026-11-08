extends SceneTree
const MB := preload("res://re4/MeshBuilder.gd")
const TP := preload("res://re4/TplTexture.gd")
const EXT := preload("res://re4/ExternalBins.gd")

func _initialize() -> void:
	var ext = EXT.new("res://../re4data/Evd/r100s03.evd")
	var ents: Array = ext.archive("em/pl00.drs")
	print("entries=", ents.size())
	for idx in [2, 5, 13, 14, 15, 17, 18, 20, 21]:
		var b: PackedByteArray = ext.read_entry("em/pl00.drs", idx)
		var m: Dictionary = MB.parse(b)
		var tb: PackedByteArray = ext.read_entry("em/pl00.drs", idx)
		var t: Array = TP.palette_textures(tb)
		print("e", idx, " size=", b.size(), " ok=", m.get("ok", false),
			" parts=", (m.get("parts", []) as Array).size(), " vtx=", m.get("nVtx", -1),
			" ntex=", m.get("nTex", -1), " tpl_n=", t.size(), " err=", m.get("error", ""))
	print("keys14=", MB.parse(ext.read_entry("em/pl00.drs", 14)).keys())
	quit()
