extends SceneTree
## The two new tools: a bare .tpl dumped as PNG, and etc/moji8.tpl turned into a bitmap font.
## The debug font needs no code table: eprintf.cpp indexes it as `c - 0x20` over 8 x 16 cells, so
## the cell index is the ASCII code itself.
const EXP := preload("res://re4/Re4Export.gd")

const MOJI := "/home/user/workspace/re4data/etc/moji8.tpl"
const ITM := "/home/user/workspace/ss/ss/Cmn/itm00.tpl"

func _initialize() -> void:
	await _run()
	quit()

func _run() -> void:
	var out := "/home/user/workspace/frames/tplfont"
	DirAccess.make_dir_recursive_absolute(out)

	var a: Dictionary = EXP.export_tpls(MOJI, out + "/tex")
	print("T moji tpls=%d images=%d ok=%s" % [int(a["tpls"]), int(a["images"]), a["ok"]])
	var b: Dictionary = EXP.export_tpls(ITM, out + "/itm")
	print("T itm  tpls=%d images=%d ok=%s" % [int(b["tpls"]), int(b["images"]), b["ok"]])

	var f: Dictionary = EXP.export_bitmap_font(MOJI, out, 8, 16, 0x20)
	print("T font ok=%s glyphs=%d cell=%s codes=0x%02X..0x%02X atlas=%s" % [f["ok"],
		int(f["glyphs"]), f["cell"], int(f["codes"].x), int(f["codes"].y), f["atlas"]])
	if not bool(f.get("ok", false)):
		print("T error %s" % f.get("error", ""))
		return

	var ff := FontFile.new()
	var err: int = ff.load_bitmap_font(out + "/moji8.fnt")
	print("T load %s" % ("ok" if err == OK else str(err)))
	if err != OK:
		return

	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.07)
	bg.size = Vector2(1160, 300)
	get_root().add_child(bg)
	var lines := [
		"The quick brown fox jumps over the lazy dog",
		"ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789",
		"abcdefghijklmnopqrstuvwxyz !\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~",
	]
	var y := 24
	for s in lines:
		var lab := Label.new()
		lab.add_theme_font_override("font", ff)
		lab.add_theme_font_size_override("font_size", 24)
		lab.add_theme_color_override("font_color", Color(0.90, 0.93, 0.90))
		lab.position = Vector2(20, y)
		lab.text = s
		get_root().add_child(lab)
		y += 52
	var note := Label.new()
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color(0.55, 0.58, 0.56))
	note.position = Vector2(20, 210)
	note.text = "etc/moji8.tpl -> BMFont: 96 глифов 8x16 (ASCII 0x20..0x7F), шаг 8, атлас %dx%d" % [
		int(f["atlas"].x), int(f["atlas"].y)]
	get_root().add_child(note)
	var note2 := Label.new()
	note2.add_theme_font_size_override("font_size", 13)
	note2.add_theme_color_override("font_color", Color(0.55, 0.58, 0.56))
	note2.position = Vector2(20, 232)
	note2.text = "это шрифт дебаг-принтера (eprintf.cpp:210), а не игрового HUD"
	get_root().add_child(note2)
	await process_frame
	await process_frame
	await process_frame
	get_root().get_texture().get_image().save_png(out + "/moji8_line.png")
	print("T saved %s/moji8_line.png" % out)
