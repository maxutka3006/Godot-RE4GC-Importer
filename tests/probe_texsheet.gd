extends SceneTree
## Contact sheet of the common palette: every texture decoded by the importer, with its index
## burned in, so the black ones can be judged by eye against the rest.

const TP = preload("res://re4/TplTexture.gd")
const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const DAS := "res://../re4data/St1/r100.das"
const OUT := "res://../frames/tex_sheet.png"
const CELL := 112
const COLS := 10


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
		var tpl: Dictionary = TP.parse(data.slice(base, data.size()))
		var texs: Array = tpl.get("textures", [])
		@warning_ignore("integer_division")
		var rows: int = (texs.size() + COLS - 1) / COLS
		print("SHEET texs=%d rows=%d" % [texs.size(), rows])
		var sheet := Image.create(COLS * CELL, rows * (CELL + 12), false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.12, 0.12, 0.14, 1.0))
		var i := 0
		for tx in texs:
			var img: Image = TP.to_image(tx)
			if img == null:
				i += 1
				continue
			img.convert(Image.FORMAT_RGBA8)
			# fit into the cell keeping the aspect
			var s: float = minf(float(CELL) / float(img.get_width()), float(CELL) / float(img.get_height()))
			var nw: int = maxi(1, int(img.get_width() * s))
			var nh: int = maxi(1, int(img.get_height() * s))
			img.resize(nw, nh, Image.INTERPOLATE_BILINEAR)
			@warning_ignore("integer_division")
			var x: int = (i % COLS) * CELL + (CELL - nw) / 2
			@warning_ignore("integer_division")
			var y: int = (i / COLS) * (CELL + 12) + (CELL - nh) / 2
			sheet.blit_rect(img, Rect2i(0, 0, nw, nh), Vector2i(x, y))
			i += 1
		sheet.save_png(OUT)
		print("SAVED %s" % OUT)
		break
	quit()
