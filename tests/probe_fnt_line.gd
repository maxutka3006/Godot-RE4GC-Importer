extends SceneTree
## Draws the pangram with the RE4 PAL font: every letter is mapped to its game glyph code,
## a space is the synthetic id 32 the converter adds (the game has no space glyph at all).
const MF := preload("res://re4/MesFont.gd")

func _initialize() -> void:
	await _run()
	quit()

func _code(c: int) -> int:
	if c >= 65 and c <= 90:
		return 0x80 + 39 + (c - 65)
	if c >= 97 and c <= 122:
		return 0x80 + 65 + (c - 97)
	if c >= 48 and c <= 57:
		return 0x80 + 3 + (c - 48)
	if c == 46:
		return 0x80 + 21
	if c == 44:
		return 0x80 + 20
	return 32

func _run() -> void:
	var out := "/home/user/workspace/frames/fnt2"
	DirAccess.make_dir_recursive_absolute(out)
	var d: PackedByteArray = FileAccess.get_file_as_bytes("/home/user/workspace/font/font/common_p.fnt")
	var b: Dictionary = MF.to_bmfont("common_p", d, 32, 32, "common_p.png", 8)
	if not b.get("ok", false):
		print("L convert failed: %s" % b.get("error", ""))
		return
	(b["image"] as Image).save_png(out + "/common_p.png")
	var fnt := FileAccess.open(out + "/common_p.fnt", FileAccess.WRITE)
	fnt.store_string(String(b["text"]))
	fnt.close()
	var ff := FontFile.new()
	var err: int = ff.load_bitmap_font(out + "/common_p.fnt")
	print("L glyphs=%d space=8 load=%s" % [int(b["glyphs"]), "ok" if err == OK else str(err)])
	if err != OK:
		return
	var sentence := "The quick brown fox jumps over the lazy dog."
	var s := ""
	for i in sentence.length():
		s += String.chr(_code(sentence.unicode_at(i)))
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.09, 0.10)
	bg.size = Vector2(1100, 220)
	get_root().add_child(bg)
	var lab := Label.new()
	lab.add_theme_font_override("font", ff)
	lab.add_theme_font_size_override("font_size", 32)
	lab.add_theme_color_override("font_color", Color(0.92, 0.92, 0.94))
	lab.position = Vector2(20, 60)
	lab.text = s
	get_root().add_child(lab)
	var note := Label.new()
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color(0.55, 0.55, 0.60))
	note.position = Vector2(20, 165)
	note.text = "common_p.fnt, 191 глиф, 32x32; строка собрана из кодов игры (A=0x%02X, a=0x%02X, пробел = id 32)" % [_code(65), _code(97)]
	get_root().add_child(note)
	await process_frame
	await process_frame
	await process_frame
	get_root().get_texture().get_image().save_png(out + "/line.png")
	print("L saved %s/line.png" % out)
