extends SceneTree
## Port check on real files: the expected numbers come from the Python tool runs.

const P = preload("res://re4/RE4BinaryParser.gd")
const DATA := "/home/user/workspace/re4data"

func sha256(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish().hex_encode()

func tags(entries: Array) -> String:
	var c := {}
	for e in entries:
		c[e.tag] = int(c.get(e.tag, 0)) + 1
	var keys: Array = c.keys()
	keys.sort()
	var out: Array = []
	for k in keys:
		out.append("%s%d" % [k, c[k]])
	return " ".join(out)

func read_all(path: String) -> PackedByteArray:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("no such file " + path)
		return PackedByteArray()
	var b := f.get_buffer(f.get_length())
	f.close()
	return b

func _initialize() -> void:
	var t0 := Time.get_ticks_msec()

	# --- 1. yz2 on r100.das (body from 0x400) ---
	var raw := read_all(DATA + "/St1/r100.das")
	var yz: Dictionary = P.yz2_decode(raw, P.TABLE_SIZE)
	if not yz.ok:
		print("yz2 ERROR: ", yz.error)
		quit(1)
		return
	var t1 := Time.get_ticks_msec()
	print("yz2: packed %x -> unpacked %x, read %x, %d ms" % [yz.packed, yz.unpacked, yz.used, t1 - t0])
	print("yz2: sha256 of the body ", sha256(yz.data), " | first body byte %02x" % yz.data[3])

	var das: Dictionary = P.parse_container(raw, "r100.das")
	if not das.ok:
		print("r100.das ERROR: ", das.error)
		quit(1)
		return
	print("r100.das kind=%s records %d | compressed=%s" % [das.kind, das.entries.size(), das.info.compressed])
	print("  tags: ", tags(das.entries))
	print("  [0] %s %d bytes, arc_no %d" % [das.entries[0].tag, das.entries[0].size, das.entries[0].arc_no])

	# --- 2. the model .bin ---
	var pl := P.open_container(DATA + "/em/pl00.drs")
	if pl.ok:
		print("pl00.drs kind=%s records %d" % [pl.kind, pl.entries.size()])
		print("  tags: ", tags(pl.entries))
		var bin0: Dictionary = P.parse_bin_model(pl.entries[0].data)
		if bin0.ok:
			print("  pl00:0 version %x parts %d shift %d scale %.4f vertices %d textures %d blend %d roots %d" % [
				bin0.version, bin0.n_parts, bin0.shift, bin0.scale, bin0.n_vtx, bin0.n_tex,
				bin0.blend.size(), bin0.roots.size()])
			print("  part 3: parent %d pos %s" % [bin0.parts[3].parent, str(bin0.parts[3].pos)])
		else:
			print("  pl00:0 ERROR ", bin0.error)
	else:
		print("pl00.drs ERROR: ", pl.error)

	# --- 3. the other containers ---
	for f in ["/em/em10.drs", "/Evd/r100s03.evd", "/St1/r100_00.dat"]:
		var c := P.open_container(DATA + f)
		if c.ok:
			print("%s kind=%s records %d | %s" % [f.get_file(), c.kind, c.entries.size(), tags(c.entries)])
		else:
			print("%s ERROR %s" % [f.get_file(), c.error])

	# --- 4. the ETM nested in r100.das ---
	for e in das.entries:
		if e.tag == "ETM":
			var etm: Dictionary = P.parse_etm(e.data)
			if etm.ok:
				var names: Array = []
				for it in etm.items:
					names.append(it.label)
				print("ETM: %d files, first: %s" % [etm.count, ", ".join(names.slice(0, 5))])
			else:
				print("ETM ERROR ", etm.error)
			break

	print("total %d ms" % (Time.get_ticks_msec() - t0))
	quit(0)
