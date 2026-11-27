extends SceneTree
## Does the exported BMFont answer a plain Label: 'T', 'e', 's', 't' must resolve to real cells
## and land on the ones the atlas shows, while the game's own id (0x80 + cell) stays in place.

const EXP = preload("res://re4/Re4Export.gd")
const DIR := "/home/user/workspace/re4data/font/"
const OUT := "/home/user/workspace/frames/fonts2/"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	for f in ["common_p.fnt", "common_j.fnt"]:
		var r: Dictionary = EXP.export_font(DIR + f, OUT)
		print("E %s ok=%s glyphs=%d advance=%s atlas=%s skipped=%d err=%s" % [
			f, str(r.get("ok")), int(r.get("glyphs", 0)), str(r.get("advance")),
			str(r.get("atlas")), int(r.get("skipped", 0)), str(r.get("error", ""))])
		var txt := FileAccess.get_file_as_string(OUT + f.get_basename() + ".fnt")
		var ids: Dictionary = {}
		var cells: Dictionary = {}
		for line in txt.split("\n"):
			if not line.begins_with("char id="):
				continue
			var id := _num(line, "id=")
			var x := _num(line, "x=")
			var y := _num(line, "y=")
			var w := _num(line, "width=")
			ids[id] = true
			if id >= 0x80:
				cells[id - 0x80] = [x, y, w]
		var probe := "Test"
		var out := ""
		for ch in probe:
			var c: int = ch.unicode_at(0)
			out += "'%s'=%s " % [ch, str(ids.has(c))]
		print("E   %s | всего id=%d | ячеек=%d" % [out, ids.size(), cells.size()])
		print("E   ячейка 58 (T)=%s ячейка 69 (e)=%s ячейка 83 (s)=%s ячейка 84 (t)=%s" % [
			str(cells.get(58)), str(cells.get(69)), str(cells.get(83)), str(cells.get(84))])
	print("E done")
	quit()


func _num(line: String, key: String) -> int:
	var i := line.find(key)
	if i < 0:
		return -1
	var j := i + key.length()
	var k := j
	while k < line.length() and line[k] >= "0" and line[k] <= "9":
		k += 1
	return int(line.substr(j, k - j))
