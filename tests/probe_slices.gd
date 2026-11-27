extends SceneTree
const SL = preload("res://re4/StageLoader.gd")
const RS = preload("res://re4/Re4Stage.gd")
const P = preload("res://re4/RE4BinaryParser.gd")
const TP = preload("res://re4/TplTexture.gd")

func _initialize() -> void:
	for path in ["/home/user/workspace/re4data/St1/r100.das", "/home/user/workspace/re4data/St1/r101.das"]:
		var stage: Dictionary = SL.load_stage(path, {})
		var smds: Array = RS._das_smds(stage)
		print("FILE %s smds=%d" % [path.get_file(), smds.size()])
		for sm in smds:
			var data: PackedByteArray = sm["data"]
			var tbl: int = int(sm["smd"]["tpl_table"])
			if tbl <= 0 or tbl + 4 > data.size():
				print("  smd#%d tpl_table=%d none" % [int(sm["index"]), tbl])
				continue
			var first: int = P.be_u32(data, tbl)
			@warning_ignore("integer_division")
			var n: int = first / 4
			print("  smd#%d tpl_table=%d slices=%d pal_now=%d" % [int(sm["index"]), tbl, n, (sm["palette"] as Array).size()])
			for i in n:
				var off: int = P.be_u32(data, tbl + i * 4)
				var begin: int = tbl + off
				if begin <= 0 or begin >= data.size():
					print("    slice %d off=%d bad" % [i, off])
					continue
				var pal: Array = TP.palette_textures(data.slice(begin, data.size()))
				var stub := 0
				for t in pal:
					if RS._is_flat_black(t):
						stub += 1
				print("    slice %d off=%d texs=%d stub=%d" % [i, off, pal.size(), stub])
	quit()
