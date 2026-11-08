extends SceneTree
## Step 4 check: the whole GX format set of Re4Tpl, against synthetic palettes with known pixels
## and against the md5 of the textures the Python tool decodes from the real archives.

const P = preload("res://re4/RE4BinaryParser.gd")
const T = preload("res://re4/TplTexture.gd")


func md5(d: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(d)
	return ctx.finish().hex_encode()


func _initialize() -> void:
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/syn/manifest.json"))
	var bad := 0

	print("=== synthetic: decoder against known pixels ===")
	for e in m.synthetic:
		var raw := FileAccess.get_file_as_bytes("res://tests/syn/" + str(e.tpl))
		var exp := FileAccess.get_file_as_bytes("res://tests/syn/" + str(e.rgba))
		var pr: Dictionary = T.parse(raw)
		if not pr.ok:
			print("  %-7s PARSE ERROR: %s" % [e.name, pr.error])
			bad += 1
			continue
		var tex: Dictionary = pr.textures[0]
		var img: Image = T.to_image(tex)
		var got := img.get_data()
		var diff := 0
		var first := -1
		for i in mini(got.size(), exp.size()):
			if got[i] != exp[i]:
				diff += 1
				if first < 0:
					first = i
		var pal := "-"
		if tex.clut:
			pal = "%s/%d" % [tex.pal_fmt_name, tex.pal_count]
		var extra := ""
		if diff == 0 and first < 0:
			# the lossless formats must encode back to exactly the bytes on the disc
			if tex.fmt in [T.FMT_I4, T.FMT_I8, T.FMT_IA4, T.FMT_IA8]:
				var back: PackedByteArray = T.encode(tex.fmt, img)
				extra = " | encode %s" % ("ok" if back == tex.data else "MISMATCH")
				if back != tex.data:
					bad += 1
		var verdict := "ok"
		if diff != 0 or got.size() != exp.size():
			verdict = "MISMATCH %d bytes, first at %d" % [diff, first]
			bad += 1
		print("  %-7s %-7s %dx%-3d CLUT %-10s %s%s" % [e.name, tex.fmt_name, tex.width, tex.height, pal, verdict, extra])

	print("=== real archives: formats and md5 ===")
	var want := {}
	for r in m.real:
		want["%s:%d:%d" % [r.file, int(r.entry), int(r.tex)]] = r.md5
	var seen := {}
	var n_tex := 0
	var fmts := {}
	for path in ["res://../re4data/em/pl00.drs", "res://../re4data/em/em10.drs", "res://../re4data/St1/r100.das", "res://../re4data/Evd/r100s03.evd"]:
		var full := ProjectSettings.globalize_path(path)
		var c: Dictionary = P.open_container(full)
		if not c.ok:
			print("  %s: %s" % [full.get_file(), c.error])
			bad += 1
			continue
		for e in c.entries:
			if e.tag != "TPL":
				continue
			var pr: Dictionary = T.parse(e.data)
			if not pr.ok:
				print("  %s:%d PARSE ERROR: %s" % [full.get_file(), e.index, pr.error])
				bad += 1
				continue
			for tex in pr.textures:
				n_tex += 1
				fmts[tex.fmt_name] = int(fmts.get(tex.fmt_name, 0)) + 1
				var key := "%s:%d:%d" % [full.get_file(), int(e.index), int(tex.index)]
				if not want.has(key):
					continue
				var h := md5(T.to_image(tex).get_data())
				seen[key] = h
				if h != want[key]:
					print("  %s md5 %s, expected %s" % [key, h, want[key]])
					bad += 1

	var missing := 0
	for k in want:
		if not seen.has(k):
			missing += 1
	print("  textures parsed: %d | formats: %s" % [n_tex, fmts])
	print("  md5 compared: %d of %d, missing %d" % [seen.size(), want.size(), missing])
	if missing > 0:
		bad += 1

	print("=== result: %s (%d problems) ===" % ["ok" if bad == 0 else "FAIL", bad])
	quit(0 if bad == 0 else 1)
