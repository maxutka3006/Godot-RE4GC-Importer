extends SceneTree
## Geometry and palette of the parts of Leon's archive, to tell hair from eyes by measurement.

const EXT := preload("res://re4/ExternalBins.gd")
const MB := preload("res://re4/MeshBuilder.gd")
const TP := preload("res://re4/TplTexture.gd")


func _initialize() -> void:
	var ext = EXT.new("res://../re4data/Evd")
	var ents: Array = ext.archive("em/pl00.drs")
	for i in [0, 2, 4, 5, 6, 8, 10, 12]:
		var d: PackedByteArray = ents[i].data
		var m: Dictionary = MB.parse(d)
		if not m.get("ok", false):
			print("entry %2d parse error %s" % [i, m.get("error", "")])
			continue
		var lo := Vector3(9e9, 9e9, 9e9)
		var hi := Vector3(-9e9, -9e9, -9e9)
		for p in (m.parts as Array).size():
			var a: Dictionary = MB.surface_arrays(m, p, false)
			for v in (a.vertices as PackedVector3Array):
				lo = lo.min(v)
				hi = hi.max(v)
		var texs: Array = TP.palette_textures(d)
		var uk := {}
		for p in (m.parts as Array).size():
			var t: int = int(m.parts[p].get("tex_id", -1))
			uk[t] = int(uk.get(t, 0)) + 1
		@warning_ignore("integer_division")
		print("entry %2d parts=%2d vtx=%4d texs=%d x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f" % [
				i, (m.parts as Array).size(), (m.vtx as PackedInt32Array).size() / 4, texs.size(),
				lo.x, hi.x, lo.y, hi.y, lo.z, hi.z])
		print("   tex_ids=%s" % [uk])
		for t in texs.size():
			var img: Image = (texs[t] as Texture2D).get_image()
			print("   tex %d %dx%d alpha=%d" % [t, img.get_width(), img.get_height(), img.detect_alpha()])
			if t < 6:
				img.save_png("res://../frames/pl%02d_t%d.png" % [i, t])
