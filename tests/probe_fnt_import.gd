extends SceneTree
## Converts Font/*.fnt into AngelCode BMFont and lets Godot's own FontFile read it back,
## then draws a line of glyph codes with that font.
const MF := preload("res://re4/MesFont.gd")

const JOBS := [
	{"file": "common_p.fnt", "w": 32, "h": 32},
	{"file": "sscrn_p.fnt", "w": 32, "h": 32},
	{"file": "system_j.fnt", "w": 20, "h": 20},
	{"file": "stage1_j.fnt", "w": 28, "h": 28},
]

var fonts := {}
var sizes := {}

func _initialize() -> void:
	await _run()
	quit()

func _run() -> void:
	var out := "/home/user/workspace/frames/fnt2"
	for job in JOBS:
		var f: String = String(job["file"])
		var stem: String = f.get_basename()
		var d: PackedByteArray = FileAccess.get_file_as_bytes("/home/user/workspace/font/font/" + f)
		if d.is_empty():
			print("F %s missing" % f)
			continue
		var b: Dictionary = MF.to_bmfont(stem, d, int(job["w"]), int(job["h"]), stem + ".png")
		if not b.get("ok", false):
			print("F %s convert failed: %s" % [f, b.get("error", "")])
			continue
		var img: Image = b["image"]
		img.save_png(out + "/" + stem + ".png")
		var fnt := FileAccess.open(out + "/" + stem + ".fnt", FileAccess.WRITE)
		fnt.store_string(String(b["text"]))
		fnt.close()
		var ff := FontFile.new()
		var err: int = ff.load_bitmap_font(out + "/" + stem + ".fnt")
		print("F %s bytes=%d atlas=%s glyphs=%d codes=0x%X..0x%X adv=%d..%d font=%s" % [
			f, d.size(), str(b["atlas"]), int(b["glyphs"]),
			(b["codes"] as Vector2i).x, (b["codes"] as Vector2i).y,
			int(b["advance_min"]), int(b["advance_max"]),
			"ok" if err == OK else "err %d" % err])
		if err == OK:
			fonts[stem] = ff
			sizes[stem] = int(job["h"])
	await _render(out + "/shot.png")

func _codes(from: int, to: int) -> String:
	var s := ""
	for c in range(from, to + 1):
		s += String.chr(c)
	return s

func _render(path: String) -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.09, 0.10)
	bg.size = Vector2(1024, 520)
	get_root().add_child(bg)
	var y := 10.0
	for stem in ["common_p", "sscrn_p", "system_j", "stage1_j"]:
		if not fonts.has(stem):
			continue
		var lab := Label.new()
		lab.add_theme_font_override("font", fonts[stem])
		lab.add_theme_font_size_override("font_size", int(sizes[stem]))
		lab.add_theme_color_override("font_color", Color(0.90, 0.90, 0.92))
		lab.position = Vector2(12, y)
		lab.text = _codes(0x80, 0x9F)
		get_root().add_child(lab)
		var note := Label.new()
		note.add_theme_color_override("font_color", Color(0.55, 0.55, 0.60))
		note.add_theme_font_size_override("font_size", 12)
		note.position = Vector2(12, y + 50.0)
		print("F label %s size=%d" % [stem, lab.get_theme_font_size("font_size")])
		note.text = "%s: коды 0x80..0x9F, своя вышина" % stem
		get_root().add_child(note)
		y += 128.0
	await process_frame
	await process_frame
	await process_frame
	var vp := get_root().get_texture()
	if vp == null:
		print("F no viewport texture")
		return
	var shot: Image = vp.get_image()
	shot.save_png(path)
	print("F saved %s" % path)
