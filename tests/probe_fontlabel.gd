extends SceneTree
## The end of the road: the exported BMFont must load as a Godot font and answer a Label that
## types "Test", while the game's own id (0x80 + cell) still resolves to the same picture.

const EXP = preload("res://re4/Re4Export.gd")
const DIR := "/home/user/workspace/re4data/font/"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://tests/tmp/fonts")
	var r: Dictionary = EXP.export_font(DIR + "common_p.fnt", "res://tests/tmp/fonts")
	print("L export ok=%s glyphs=%d" % [str(r.get("ok")), int(r.get("glyphs", 0))])
	var f := FontFile.new()
	var err: int = f.load_bitmap_font("res://tests/tmp/fonts/common_p.fnt")
	print("L load_bitmap_font err=%d" % err)
	for code in [0x54, 0x65, 0x73, 0x74, 0x20, 0xBA, 0xBF]:
		print("L  id %d (%s) has_char=%s" % [code, char(code) if code >= 0x20 and code < 0x7F else "game", str(f.has_char(code))])
	var sz: Vector2 = f.get_string_size("Test", HORIZONTAL_ALIGNMENT_LEFT, -1, 32)
	print("L \"Test\" при 32 px = %s" % str(sz))
	print("L \"Test\" при 64 px = %s" % str(f.get_string_size("Test", HORIZONTAL_ALIGNMENT_LEFT, -1, 64)))
	print("L done")
	quit()
