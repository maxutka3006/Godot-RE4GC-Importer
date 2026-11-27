extends SceneTree
## Every entry of pl00.drs with its vertex count, and every palette texture it carries, dumped:
## which entry is the head mesh and which entry is Leon's face atlas can only be told by looking.

const EXT = preload("res://re4/ExternalBins.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const TP = preload("res://re4/TplTexture.gd")
const OUT := "/home/user/workspace/frames/pal"


func _initialize() -> void:
	_go()


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var ext = EXT.new("/home/user/workspace/re4data/Evd")
	var entries: Array = ext.archive("em/pl00.drs")
	print("L entries=%d" % entries.size())
	for i in range(0, mini(entries.size(), 20)):
		var d: PackedByteArray = entries[i].data
		var m: Dictionary = MB.parse(d)
		if m.get("ok", false):
			var heads: Array = m.get("heads", [])
			var info := ""
			if not heads.is_empty():
				var h0: Dictionary = heads[0]
				info = "center=%s" % str(h0.get("center", Vector3.ZERO))
			print("L [%d] mesh heads=%d verts=%s %s" % [i, heads.size(),
					str(h0_verts(heads)), info])
		var pt: Array = TP.palette_textures(d)
		if pt.is_empty():
			continue
		var desc := ""
		for k in pt.size():
			var t = pt[k]
			if t == null:
				continue
			desc += "%dx%d " % [t.get_width(), t.get_height()]
			var im: Image = t.get_image()
			if im != null:
				if im.is_compressed():
					im.decompress()
				im.save_png("%s/e%02d_%d.png" % [OUT, i, k])
		print("L [%d] palette texs=%d %s" % [i, pt.size(), desc])
	quit()


func h0_verts(heads: Array) -> int:
	if heads.is_empty():
		return 0
	return int((heads[0] as Dictionary).get("n_vert", 0))
