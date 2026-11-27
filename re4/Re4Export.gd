extends RefCounted
## Textures out of the archives that carry no scroll records: the HUD palette in core.das
## (CORE_COCKPIT_TEXTURE, slot 0x1D — an IdTexData of version 0xB holding 64 TPLs) and the title
## screen set in SS/<lang>/title.dat (three IdTexData blocks of the same version). Neither one is
## addressed by a counter we can trust, and both keep their TPLs back to back, so a TPL is found
## by its magic: 0x0020AF30, word-aligned in every archive seen so far.
##
## Also exports an RE4 `.fnt` as an AngelCode BMFont plus its atlas PNG, which Godot imports with
## its own font importer, so the game's text can be drawn by an ordinary Label.

const TP := preload("res://re4/TplTexture.gd")
const P := preload("res://re4/RE4BinaryParser.gd")
const MF := preload("res://re4/MesFont.gd")

const TPL_MAGIC := 0x0020AF30


static func be32(d: PackedByteArray, p: int) -> int:
	if p < 0 or p + 4 > d.size():
		return -1
	return (d[p] << 24) | (d[p + 1] << 16) | (d[p + 2] << 8) | d[p + 3]


static func _read(path: String) -> PackedByteArray:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return PackedByteArray()
	var d: PackedByteArray = f.get_buffer(f.get_length())
	f.close()
	return d


## The archive's entries, or the whole file as one entry when it does not parse as a container.
static func _entries(path: String, d: PackedByteArray) -> Array:
	var c: Dictionary = P.parse_container(d, path.get_file())
	if bool(c.get("ok", false)):
		return c["entries"]
	return [{"tag": path.get_extension().to_upper(), "index": 0, "data": d}]


## Exports every TPL of every entry as PNG. `prefix` names the files.
static func export_tpls(path: String, out_dir: String, prefix: String = "") -> Dictionary:
	var res := {"ok": false, "error": "", "entries": 0, "tpls": 0, "images": 0, "files": [],
		"skipped": 0}
	var d: PackedByteArray = _read(path)
	if d.is_empty():
		res["error"] = "cannot read %s" % path
		return res
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var stem: String = prefix if prefix != "" else path.get_file().get_basename()
	var ents: Array = _entries(path, d)
	res["entries"] = ents.size()
	for e in ents:
		var data: PackedByteArray = e["data"]
		var tag: String = String(e.get("tag", ""))
		var idx: int = int(e.get("index", 0))
		var tpl_no := 0
		var pos := 0
		while pos + 12 <= data.size():
			if be32(data, pos) != TPL_MAGIC:
				pos += 4
				continue
			var t: Dictionary = TP.parse(data.slice(pos))
			if not bool(t.get("ok", false)):
				# a magic inside pixel data: the version matches by construction, the rest does not
				res["skipped"] = int(res["skipped"]) + 1
				pos += 4
				continue
			res["tpls"] = int(res["tpls"]) + 1
			var imgs: Array = t["textures"]
			for k in imgs.size():
				var tex: Dictionary = imgs[k]
				var img: Image = TP.to_image(tex)
				if img == null:
					continue
				var name: String = "%s_%s%03d_t%02d_%dx%d%s.png" % [stem, tag.to_lower(), idx, tpl_no,
					int(tex["width"]), int(tex["height"]),
					"" if imgs.size() == 1 else "_%d" % k]
				var err: int = img.save_png(out_dir.path_join(name))
				if err != OK:
					res["error"] = "cannot write %s" % name
					return res
				res["files"].append(name)
				res["images"] = int(res["images"]) + 1
			tpl_no += 1
			pos += 4
	res["ok"] = not res["files"].is_empty()
	if not res["ok"] and res["error"] == "":
		res["error"] = "no readable TPL in %s" % path.get_file()
	return res


## The cell size of a message font. mes.cpp gives it only for the six fonts it names
## (`0x1C` = 28 for the Japanese ones, `0x20` = 32 for the PAL ones, `0x14` = 20 for the two
## error-screen fonts); for the rest it was measured from the atlas by the ink profile.
static func font_cell(file_name: String) -> int:
	var n: String = file_name.get_file().get_basename().to_lower()
	if n == "dvd_j" or n == "system_j":
		return 20
	if n.ends_with("_p"):
		return 32
	return 28


## Every archive under `dir`, each into its own subfolder. The interface set is 600-odd loose
## `.dat` / `.tpl` / `.eff` files spread over three folders, one archive per screen, and walking
## them through a file dialog one at a time is not a workflow. A file that carries no TPL is
## skipped, not failed: `.eff` particles and `.uwf` sit in the same folders and hold no textures.
static func export_dir(dir: String, out_dir: String) -> Dictionary:
	var res := {"ok": false, "error": "", "entries": 0, "tpls": 0, "images": 0, "files": [],
		"skipped": 0, "archives": 0, "errors": []}
	for name in DirAccess.get_files_at(dir):
		var p: String = dir.path_join(name)
		var dst: String = out_dir.path_join(name.get_basename())
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dst))
		var r := export_tpls(p, dst)
		if bool(r.get("ok", false)):
			res["archives"] += 1
			res["entries"] += int(r["entries"])
			res["tpls"] += int(r["tpls"])
			res["images"] += int(r["images"])
			res["files"].append_array(r["files"])
		else:
			res["skipped"] += 1
			# the .bin half of a screen carries no palette and shares its folder with the .tpl half
			# that does, so a folder is dropped again only when this very file left it empty
			if DirAccess.get_files_at(dst).is_empty():
				DirAccess.remove_absolute(ProjectSettings.globalize_path(dst))
			if res["errors"].size() < 8:
				res["errors"].append("%s: %s" % [name, String(r.get("error", "no texture"))])
	for d in DirAccess.get_directories_at(dir):
		var r2 := export_dir(dir.path_join(d), out_dir.path_join(d))
		res["archives"] += int(r2["archives"])
		res["entries"] += int(r2["entries"])
		res["tpls"] += int(r2["tpls"])
		res["images"] += int(r2["images"])
		res["skipped"] += int(r2["skipped"])
		res["files"].append_array(r2["files"])
		for e in r2["errors"]:
			if res["errors"].size() < 8:
				res["errors"].append(e)
	res["ok"] = int(res["archives"]) > 0
	if not bool(res["ok"]):
		res["error"] = "no TPL under %s" % dir
	return res


## `.fnt` -> `<stem>.fnt` (BMFont) + `<stem>.png`.
static func export_font(path: String, out_dir: String, cell: int = 0) -> Dictionary:
	var res := {"ok": false, "error": "", "glyphs": 0, "atlas": Vector2i.ZERO, "files": [],
		"advance": Vector2i.ZERO, "skipped": 0}
	var d: PackedByteArray = _read(path)
	if d.is_empty():
		res["error"] = "cannot read %s" % path
		return res
	var stem: String = path.get_file().get_basename()
	var c: int = cell if cell > 0 else font_cell(path)
	# Space is not a glyph in the game: MesData.getSpaceWidth() returns 13 for Japanese and 8
	# otherwise (mes.cpp), so it is added as a synthetic character.
	var space: int = 13 if stem.to_lower().ends_with("_j") else 8
	# The `_p` fonts are the Latin atlas, so their cells also answer real characters; the `_j` ones
	# are kana and kanji, where no such table exists and the game's own codes stay the only ids.
	var uni: Dictionary = MF.uni_latin() if stem.to_lower().ends_with("_p") else {}
	var bm: Dictionary = MF.to_bmfont(stem, d, c, c, stem + ".png", space, uni)
	if not bool(bm.get("ok", false)):
		res["error"] = String(bm.get("error", ""))
		return res
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var img: Image = bm["image"]
	if img.save_png(out_dir.path_join(stem + ".png")) != OK:
		res["error"] = "cannot write %s.png" % stem
		return res
	var f := FileAccess.open(out_dir.path_join(stem + ".fnt"), FileAccess.WRITE)
	if f == null:
		res["error"] = "cannot write %s.fnt" % stem
		return res
	f.store_string(String(bm["text"]))
	f.close()
	res["ok"] = true
	res["glyphs"] = int(bm["glyphs"])
	res["atlas"] = bm["atlas"]
	res["advance"] = Vector2i(int(bm["advance_min"]), int(bm["advance_max"]))
	res["skipped"] = int(bm["skipped"])
	res["files"] = [stem + ".fnt", stem + ".png"]
	return res


## A TPL cut into fixed cells -> `<stem>.fnt` (BMFont) + `<stem>.png`. Unlike a message font this
## one has no width table: the advance is the cell width for every glyph, and the character code of
## the top-left cell is `first`. etc/moji8.tpl is the debug printer's font: 8 x 16 cells, ASCII
## from 0x20 (eprintf.cpp:210).
static func export_bitmap_font(path: String, out_dir: String, char_w: int, char_h: int,
		first: int = 0x20) -> Dictionary:
	var res := {"ok": false, "error": "", "glyphs": 0, "atlas": Vector2i.ZERO, "files": [],
		"cell": Vector2i(char_w, char_h), "codes": Vector2i.ZERO}
	var d: PackedByteArray = _read(path)
	if d.is_empty():
		res["error"] = "cannot read %s" % path
		return res
	var blob := PackedByteArray()
	var pos := 0
	while pos + 12 <= d.size():
		if be32(d, pos) == TPL_MAGIC:
			blob = d.slice(pos)
			break
		pos += 4
	if blob.is_empty():
		res["error"] = "no TPL in %s" % path.get_file()
		return res
	var t: Dictionary = TP.parse(blob)
	var imgs: Array = t.get("textures", []) if bool(t.get("ok", false)) else []
	if imgs.is_empty():
		res["error"] = "the tpl holds no image"
		return res
	var img: Image = TP.to_image(imgs[0])
	if img == null:
		res["error"] = "cannot decode the tpl image"
		return res
	var stem: String = path.get_file().get_basename()
	var bm: Dictionary = MF.tpl_bmfont(stem, img, char_w, char_h, first, stem + ".png")
	if not bool(bm.get("ok", false)):
		res["error"] = String(bm.get("error", ""))
		return res
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	if (bm["image"] as Image).save_png(out_dir.path_join(stem + ".png")) != OK:
		res["error"] = "cannot write %s.png" % stem
		return res
	var f := FileAccess.open(out_dir.path_join(stem + ".fnt"), FileAccess.WRITE)
	if f == null:
		res["error"] = "cannot write %s.fnt" % stem
		return res
	f.store_string(String(bm["text"]))
	f.close()
	res["ok"] = true
	res["glyphs"] = int(bm["glyphs"])
	res["atlas"] = bm["atlas"]
	res["codes"] = bm["codes"]
	res["files"] = [stem + ".fnt", stem + ".png"]
	return res
