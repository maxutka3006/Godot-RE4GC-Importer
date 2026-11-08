extends SceneTree
## Converts every .fnt of the debug disc and checks Godot's own BMFont importer takes each one.
const MF := preload("res://re4/MesFont.gd")
const DIR := "/home/user/workspace/font/font/"
const OUT := "/home/user/workspace/frames/fnt3/"
const CELL := {
	"common_j": 28, "common_p": 32, "dvd_j": 20, "event1_j": 28, "event1_p": 32,
	"event2_j": 28, "event2_p": 32, "event3_j": 28, "event3_p": 32, "event4_j": 28,
	"ss_file_j": 28, "ss_term_j": 28, "sscrn_j": 28, "sscrn_p": 32, "stage1_j": 28,
	"stage1_p": 32, "stage2_j": 28, "stage2_p": 32, "stage3_j": 28, "stage4_j": 28,
	"system_j": 20,
}

func _initialize() -> void:
	var ok := 0
	var bad := 0
	for key in CELL:
		var name: String = key
		var c: int = int(CELL[key])
		var d: PackedByteArray = FileAccess.get_file_as_bytes(DIR + name + ".fnt")
		if d.is_empty():
			print("F %s: file not read" % name)
			bad += 1
			continue
		var space: int = 13 if name.ends_with("_j") else 8
		var r: Dictionary = MF.to_bmfont(name, d, c, c, name + ".png", space)
		if not r.get("ok", false):
			print("F %s: %s" % [name, r.get("error", "")])
			bad += 1
			continue
		var f := FileAccess.open(OUT + name + ".fnt", FileAccess.WRITE)
		f.store_string(String(r["text"]))
		f.close()
		(r["image"] as Image).save_png(OUT + name + ".png")
		var font := FontFile.new()
		var err: int = font.load_bitmap_font(OUT + name + ".fnt")
		var good: bool = err == OK and font.get_height() > 0.0
		if good:
			ok += 1
		else:
			bad += 1
		print("F %-12s cell=%2d glyphs=%3d adv=%d..%d load=%s h=%.0f" % [
			name, c, int(r["glyphs"]), int(r["advance_min"]), int(r["advance_max"]),
			"ok" if good else "FAIL %d" % err, font.get_height()])
	print("F done ok=%d bad=%d" % [ok, bad])
	quit()
