extends SceneTree
## Two questions at once: are the seven dark CMPR textures uniformly filled (a real placeholder),
## and what geometry uses them (if it is foliage, the vertex colours decide whether they show).

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const DAS := "res://../re4data/St1/r100.das"
const BLACK := [1, 9, 14, 16, 18, 21, 36]


func _initialize() -> void:
	var c: Dictionary = P.open_container(DAS)
	for e in c.get("entries", []):
		if String(e["tag"]) != "SMD":
			continue
		var data: PackedByteArray = e["data"]
		var smd: Dictionary = SL.parse_csmd(data)
		if int(smd.get("n_model", 0)) < 18:
			continue
		var tbl: int = int(smd.get("tpl_table", 0))
		var base: int = tbl + P.be_u32(data, tbl)
		var _n: int = P.be_u32(data, base + 4)
		var darr: int = P.be_u32(data, base + 8)
		for idx in BLACK:
			var d: int = base + darr + idx * 8
			var th: int = base + P.be_u32(data, d)
			var h: int = P.be_u16(data, th)
			var w: int = P.be_u16(data, th + 2)
			var dofs: int = base + P.be_u32(data, th + 8)
			@warning_ignore("integer_division")
			var sz: int = w * h / 2
			var words: Dictionary = {}
			var zero := 0
			@warning_ignore("integer_division")
			for k in mini(sz, 4096) / 4:
				var v: int = P.be_u32(data, dofs + k * 4)
				words[v] = int(words.get(v, 0)) + 1
				if v == 0:
					zero += 1
			var top: Array = words.keys()
			@warning_ignore("integer_division")
			print("BLACK %d %dx%d size=%d distinct=%d zero=%d/%d sample=%s" % [idx, w, h, sz, words.size(),
					zero, mini(sz, 4096) / 4, str(top.slice(0, 4))])
		break
	quit()
