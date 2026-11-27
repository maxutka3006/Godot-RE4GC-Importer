extends RefCounted
## CAPDSP (GameCube AX ADPCM, RE4 GC) -> WAV, and a stream scanner for the sound banks.
##
## The layout comes from the game's own driver (decompilation adonis-singh/re4, G4BE08):
## include/snd_drv.h describes the stream header (SND_SHD), src/game/snd_str0.cpp fixes the
## block sizes, src/game/snd_str2.cpp shows how an 0x8000-byte chunk is split between the two
## channels, src/game/snd_str3.cpp programs the AX voice with the coefficients in that header.
## This is a port of the two tools from the same project: str-extract.py and capdsp2wav.py.
##
## Header (SHD), big endian, 0x7C bytes padded to 0x80:
##   0x00 u32 flag      0x1 stereo, 0x4 no loop
##   0x04 u32 samples   per channel
##   0x08 u32 nibbles   data length in nibbles, both channels
##   0x0C u32 rate      sample rate (32000 in the retail streams)
##   0x10 u32 start_nbl, 0x14 lptop_nbl, 0x18 lpend_nbl
##   0x1C u32 offset    ARAM address, unused here
##   0x20 s16 coef[16]  left: a1[8] then a2[8]
##   0x40 s16 coefR[16] right channel, same order
##   0x60 u16 gain[2], ps[2], yn1[2], yn2[2], lps[2], lyn1[2], lyn2[2]
##
## Data starts at 0x80 in 0x8000-byte chunks; the first 0x4000 of a chunk is the left channel
## and the second 0x4000 the right one (snd_str2.cpp posts the two DMAs from src and src+0x4000),
## a mono stream uses the whole chunk. Frames are 8 bytes: one header byte (predictor 0..7 in
## the high nibble, scale 0..12 in the low one) and 7 data bytes = 14 nibbles, high one first.
## The predictor state is never reset, not even between chunks: the console feeds one voice.

const HEADER_SIZE := 0x80
const BUFF_SIZE := 0x4000
const BUFF_ONE := 0x8000
const FRAME_BYTES := 8
const FRAME_SAMPLES := 14


static func be32(d: PackedByteArray, p: int) -> int:
	if p < 0 or p + 4 > d.size():
		return -1
	return (d[p] << 24) | (d[p + 1] << 16) | (d[p + 2] << 8) | d[p + 3]


static func be16s(d: PackedByteArray, p: int) -> int:
	if p < 0 or p + 2 > d.size():
		return 0
	var v: int = (d[p] << 8) | d[p + 1]
	return v - 0x10000 if v & 0x8000 else v


static func be16(d: PackedByteArray, p: int) -> int:
	if p < 0 or p + 2 > d.size():
		return 0
	return (d[p] << 8) | d[p + 1]


## The 0x80-byte stream header at `at`, without decoding anything.
static func read_shd(d: PackedByteArray, at: int) -> Dictionary:
	var r := {"ok": false, "error": "", "flag": 0, "stereo": false, "no_loop": false,
		"samples": 0, "nibbles": 0, "rate": 0, "lptop": 0, "lpend": 0, "aram": 0,
		"coef_l": [], "coef_r": []}
	if at < 0 or at + HEADER_SIZE > d.size():
		r["error"] = "no 0x80-byte header at 0x%x" % at
		return r
	var flag: int = be32(d, at)
	if flag == 0 or (flag & ~0x7) != 0:
		r["error"] = "flag 0x%x is not a stream" % flag
		return r
	var samples: int = be32(d, at + 0x04)
	var nibbles: int = be32(d, at + 0x08)
	var rate: int = be32(d, at + 0x0C)
	if samples <= 0 or nibbles <= 0:
		r["error"] = "header has no data"
		return r
	if rate < 8000 or rate > 96000:
		r["error"] = "implausible sample rate %d" % rate
		return r
	# 8 bytes hold 14 samples and 16 nibbles: one nibble is 0.875 of a sample. `nibbles` counts
	# one channel, not both — bio4evt_002.capdsp has flag 1 (stereo), 1 784 991 nibbles and
	# 1 561 867 samples, and 1 784 991 * 0.875 is 1 561 867 to the digit.
	var per_channel: float = float(nibbles) * 0.875
	if absf(float(samples) - per_channel) > maxf(32.0, per_channel * 0.02):
		r["error"] = "%d samples do not match %d nibbles" % [samples, nibbles]
		return r
	var cl: Array = []
	var cr: Array = []
	for i in 16:
		cl.append(be16s(d, at + 0x20 + i * 2))
		cr.append(be16s(d, at + 0x40 + i * 2))
	r["ok"] = true
	r["flag"] = flag
	r["stereo"] = (flag & 0x1) != 0
	r["no_loop"] = (flag & 0x4) != 0
	r["samples"] = samples
	r["nibbles"] = nibbles
	r["rate"] = rate
	r["lptop"] = be32(d, at + 0x14)
	r["lpend"] = be32(d, at + 0x18)
	r["aram"] = be32(d, at + 0x1C)
	r["coef_l"] = cl
	r["coef_r"] = cr
	return r


## Bytes the driver reads for this stream (snd_str0.cpp): nibbles/2 per channel, doubled for
## stereo, rounded up to a whole 0x8000 DVD block.
static func data_size(shd: Dictionary) -> int:
	var nib: int = int(shd.get("nibbles", 0))
	@warning_ignore("integer_division")
	var size: int = nib / 2 * 2 if bool(shd.get("stereo", false)) else nib / 2
	if size % BUFF_ONE != 0:
		@warning_ignore("integer_division")
		size = (size / BUFF_ONE + 1) * BUFF_ONE
	return size


## Bytes that belong to the stream itself, without the DVD rounding: a bank stores its streams
## back to back, while a standalone `.capdsp` pads the data to whole 0x8000 blocks.
static func data_exact(shd: Dictionary) -> int:
	var nib: int = int(shd.get("nibbles", 0))
	@warning_ignore("integer_division")
	var per: int = nib / 2
	return per * 2 if bool(shd.get("stereo", false)) else per


## One channel's bytes, keeping the predictor state between calls.
static func _decode_channel(block: PackedByteArray, coef: Array, yn1: int, yn2: int) -> Dictionary:
	var out := PackedInt32Array()
	var n: int = block.size() - block.size() % FRAME_BYTES
	var y1 := yn1
	var y2 := yn2
	var i := 0
	while i < n:
		var head: int = block[i]
		var p: int = (head >> 4) & 0x7
		var scale: int = head & 0xF
		var c1: int = int(coef[p])
		var c2: int = int(coef[8 + p])
		var j: int = i + 1
		var end: int = i + FRAME_BYTES
		while j < end:
			var b: int = block[j]
			for k in 2:
				var nib: int = (b >> 4) if k == 0 else (b & 0xF)
				var s: int = nib - 16 if nib > 7 else nib
				var v: int = (s << scale) + ((c1 * y1 + c2 * y2) >> 11)
				if v > 32767:
					v = 32767
				elif v < -32768:
					v = -32768
				out.append(v)
				y2 = y1
				y1 = v
			j += 1
		i += FRAME_BYTES
	return {"ok": true, "samples": out, "yn1": y1, "yn2": y2}


## The whole stream at `at` as two sample lists (right mirrors left when mono).
static func decode(d: PackedByteArray, at: int, shd: Dictionary, limit: int = 0) -> Dictionary:
	var res := {"ok": false, "error": "", "left": PackedInt32Array(), "right": PackedInt32Array(),
		"rate": 0, "samples": 0}
	if not bool(shd.get("ok", false)):
		res["error"] = String(shd.get("error", "no header"))
		return res
	var size: int = data_exact(shd)
	var have: int = d.size() - at - HEADER_SIZE
	if have < size:
		size = have
	if size <= 0:
		res["error"] = "no data after the header"
		return res
	var stereo: bool = bool(shd["stereo"])
	var left := PackedInt32Array()
	var right := PackedInt32Array()
	var l1 := 0
	var l2 := 0
	var r1 := 0
	var r2 := 0
	var off: int = at + HEADER_SIZE
	var stop: int = off + size
	# A whole DVD block carries the left channel in its first 0x4000 bytes and the right one in the
	# second; the tail of a bank stream is shorter than a block and then falls into two halves of
	# its own length.
	while off < stop:
		var span: int = mini(BUFF_ONE, stop - off)
		var lb: PackedByteArray
		var rb: PackedByteArray
		if stereo:
			@warning_ignore("integer_division")
			var half: int = BUFF_SIZE if span == BUFF_ONE else span / 2
			lb = d.slice(off, off + half)
			rb = d.slice(off + half, off + span)
		else:
			lb = d.slice(off, off + span)
		var cl: Dictionary = _decode_channel(lb, shd["coef_l"], l1, l2)
		left.append_array(cl["samples"])
		l1 = int(cl["yn1"])
		l2 = int(cl["yn2"])
		if stereo:
			var cr: Dictionary = _decode_channel(rb, shd["coef_r"], r1, r2)
			right.append_array(cr["samples"])
			r1 = int(cr["yn1"])
			r2 = int(cr["yn2"])
		off += span
	if not stereo:
		right = left
	if limit > 0 and limit < left.size():
		left.resize(limit)
		if right.size() >= limit:
			right.resize(limit)
	res["ok"] = true
	res["left"] = left
	res["right"] = right
	res["rate"] = int(shd["rate"])
	res["samples"] = left.size()
	return res


## 16-bit PCM WAV bytes.
## Little-endian regardless of what the engine's encode_u16/encode_u32 do in this version.
static func _le16(b: PackedByteArray, v: int) -> void:
	b.append(v & 0xFF)
	b.append((v >> 8) & 0xFF)


static func _le32(b: PackedByteArray, v: int) -> void:
	b.append(v & 0xFF)
	b.append((v >> 8) & 0xFF)
	b.append((v >> 16) & 0xFF)
	b.append((v >> 24) & 0xFF)


static func to_wav(left: PackedInt32Array, right: PackedInt32Array, rate: int, mono: bool = false) -> PackedByteArray:
	var n: int = mini(left.size(), right.size())
	var ch: int = 1 if mono else 2
	var data := PackedByteArray()
	data.resize(n * 2 * ch)
	var p := 0
	for i in n:
		var a: int = left[i]
		if mono:
			@warning_ignore("integer_division")
			data.encode_s16(p, (a + int(right[i])) / 2)
			p += 2
		else:
			data.encode_s16(p, a)
			data.encode_s16(p + 2, int(right[i]))
			p += 4
	# The chunk ids go out as literal ASCII: PackedByteArray.encode_u32 writes these numbers
	# little-endian in Godot 4.7, so the magic constants came out as "FFIR"/"EVAW" and the file
	# would not open anywhere (Audacious: "The file format could not be determined").
	var h := PackedByteArray()
	h.append_array("RIFF".to_ascii_buffer())
	_le32(h, 36 + data.size())
	h.append_array("WAVE".to_ascii_buffer())
	h.append_array("fmt ".to_ascii_buffer())
	_le32(h, 16)
	_le16(h, 1)                          # PCM
	_le16(h, ch)
	_le32(h, rate)
	_le32(h, rate * ch * 2)
	_le16(h, ch * 2)
	_le16(h, 16)
	h.append_array("data".to_ascii_buffer())
	_le32(h, data.size())
	h.append_array(data)
	return h


## Every stream header in the file. A bank packs its streams back to back, so the data of one
## ends where the next header starts; a standalone stream pads its data to whole 0x8000 DVD
## blocks. Both are taken: the header's own sample and nibble counts say exactly how many bytes
## follow, and that span is what the next header is measured from. Requiring the padded end to
## be a header, as this did at first, rejects every packed bank outright.
static func scan(d: PackedByteArray) -> Dictionary:
	var found: Array = []
	var taken := -1
	var off := 0
	while off + HEADER_SIZE <= d.size():
		# The flag word of a header is 1..7, so its first three bytes are zero; testing those is
		# a great deal cheaper than reading a full header at every word of a megabyte bank.
		if d[off] != 0 or d[off + 1] != 0 or d[off + 2] != 0 or d[off + 3] == 0 or d[off + 3] > 7:
			off += 4
			continue
		var shd: Dictionary = read_shd(d, off)
		if not bool(shd.get("ok", false)):
			off += 4
			continue
		var exact: int = data_exact(shd)
		if exact <= 0 or off + HEADER_SIZE + exact > d.size() or off < taken:
			off += 4
			continue
		found.append({"offset": off, "size": exact, "rate": int(shd["rate"]),
			"stereo": bool(shd["stereo"]), "samples": int(shd["samples"]),
			"seconds": float(shd["samples"]) / float(shd["rate"])})
		# no header can start inside the data of this stream
		taken = off + HEADER_SIZE + exact
		off = taken
	return {"ok": found.size() > 0, "streams": found}


## Reads `path` (.capdsp, .sbb or .snd), writes one .wav per stream into `out_dir`.
static func import_file(path: String, out_dir: String) -> Dictionary:
	var res := {"ok": false, "error": "", "kind": "", "streams": 0, "files": [],
		"seconds": 0.0, "rate": 0, "stereo": false, "size": 0}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		res["error"] = "cannot open %s (%d)" % [path, FileAccess.get_open_error()]
		return res
	var d: PackedByteArray = f.get_buffer(f.get_length())
	f.close()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var stem: String = path.get_file().get_basename()
	var streams: Array = []
	var whole: Dictionary = read_shd(d, 0)
	var single := false
	if bool(whole.get("ok", false)):
		# a standalone stream is its header, its data and at most one block of DVD padding, and
		# the padding is not followed by another header: otherwise this is a bank whose first
		# stream happens to fit in a block
		var need: int = HEADER_SIZE + data_exact(whole)
		var tail: int = d.size() - need
		single = tail >= 0 and tail < BUFF_ONE and not bool(read_shd(d, need).get("ok", false))
	if single:
		streams.append({"offset": 0, "size": data_exact(whole), "rate": int(whole["rate"]),
			"stereo": bool(whole["stereo"]), "samples": int(whole["samples"])})
		res["kind"] = "stream"
	else:
		var sc: Dictionary = scan(d)
		if not bool(sc.get("ok", false)):
			res["error"] = "no CAPDSP stream found in %s" % path.get_file()
			return res
		streams = sc["streams"]
		res["kind"] = "bank"
	var total := 0.0
	var i := 0
	for s in streams:
		var shd: Dictionary = read_shd(d, int(s["offset"]))
		var pcm: Dictionary = decode(d, int(s["offset"]), shd)
		if not bool(pcm.get("ok", false)):
			res["error"] = "stream %d: %s" % [i, String(pcm.get("error", ""))]
			return res
		var name: String = "%s_%03d.wav" % [stem, i]
		var wav: PackedByteArray = to_wav(pcm["left"], pcm["right"], int(pcm["rate"]))
		var out := FileAccess.open(out_dir.path_join(name), FileAccess.WRITE)
		if out == null:
			res["error"] = "cannot write %s" % out_dir.path_join(name)
			return res
		out.store_buffer(wav)
		out.close()
		res["files"].append(name)
		res["size"] = int(res["size"]) + wav.size()
		total += float(int(pcm["samples"])) / float(int(pcm["rate"]))
		i += 1
	res["ok"] = true
	res["streams"] = streams.size()
	res["seconds"] = total
	res["rate"] = int(streams[0]["rate"])
	res["stereo"] = bool(streams[0]["stereo"])
	return res


## The stream index of a `.hed` and the bank it points into (`bio4str.hed` + `bio4bgm.sbb`). Two
## tables sit at the top of the .hed, each entry is a whole 0x80-byte CAPDSP header, and the
## payload is in the bank at the ARAM address the header carries at +0x1C (`snd_drv.h:73`
## `u32 offset; // 0x1C ARAM buffer address`): in a bank file that address is a file offset.
static func stream_table(hed: PackedByteArray, table_index: int = 0) -> Dictionary:
	var res := {"ok": false, "error": "", "count": 0, "table_at": 0, "streams": []}
	if table_index < 0 or table_index > 1 or hed.size() < 8:
		res["error"] = "no table %d" % table_index
		return res
	var table_at: int = be32(hed, table_index * 4)
	if table_at + 8 > hed.size():
		res["error"] = "table 0x%x outside the index" % table_at
		return res
	var count: int = be32(hed, table_at)
	var head: int = be32(hed, table_at + 4)
	var base: int = table_at + head
	var out: Array = []
	for i in count:
		var p: int = base + i * 4
		if p + 4 > hed.size():
			break
		var rel: int = be32(hed, p)
		if rel == 0:
			break
		var at: int = base + rel
		if at + HEADER_SIZE > hed.size():
			continue
		var shd: Dictionary = read_shd(hed, at)
		if not bool(shd.get("ok", false)):
			continue
		var nib: int = int(shd["nibbles"])
		# snd_str0.cpp reads whole 0x4000-sample frames plus one frame of slack, doubled for stereo
		@warning_ignore("integer_division")
		var size: int = (((nib / 2) / 0x4000) * 0x4000 + 0x4000) * 2
		out.append({"index": i, "header_at": at, "aram": int(shd["aram"]), "size": size,
			"rate": int(shd["rate"]), "samples": int(shd["samples"]),
			"stereo": bool(shd["stereo"]),
			"seconds": float(shd["samples"]) / float(shd["rate"])})
	res["ok"] = out.size() > 0
	res["count"] = count
	res["table_at"] = table_at
	res["streams"] = out
	return res


## Decodes the streams of a `.hed` + bank pair into WAV, one file per stream. `only` stops after
## that many streams, which is what a probe wants.
static func import_pair(hed_path: String, data_path: String, out_dir: String,
		table_index: int = 0, only: int = 0) -> Dictionary:
	var res := {"ok": false, "error": "", "kind": "pair", "streams": 0, "files": [],
		"seconds": 0.0, "rate": 0, "size": 0}
	var hed: PackedByteArray = FileAccess.get_file_as_bytes(hed_path)
	var bank: PackedByteArray = FileAccess.get_file_as_bytes(data_path)
	if hed.is_empty() or bank.is_empty():
		res["error"] = "cannot read %s or %s" % [hed_path.get_file(), data_path.get_file()]
		return res
	var tab: Dictionary = stream_table(hed, table_index)
	if not bool(tab.get("ok", false)):
		res["error"] = "no streams in %s" % hed_path.get_file()
		return res
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var stem: String = data_path.get_file().get_basename()
	var total := 0.0
	var i := 0
	for s in tab["streams"]:
		if only > 0 and i >= only:
			break
		var at: int = int(s["aram"])
		var size: int = int(s["size"])
		if at < 0 or at + size > bank.size():
			res["error"] = "stream %d: %d bytes at 0x%x outside the bank" % [i, size, at]
			return res
		var buf: PackedByteArray = hed.slice(int(s["header_at"]), int(s["header_at"]) + HEADER_SIZE)
		buf.append_array(bank.slice(at, at + size))
		var shd: Dictionary = read_shd(buf, 0)
		var pcm: Dictionary = decode(buf, 0, shd)
		if not bool(pcm.get("ok", false)):
			res["error"] = "stream %d: %s" % [i, String(pcm.get("error", ""))]
			return res
		var name: String = "%s_t%d_%03d.wav" % [stem, table_index, i]
		var wav: PackedByteArray = to_wav(pcm["left"], pcm["right"], int(pcm["rate"]))
		var out := FileAccess.open(out_dir.path_join(name), FileAccess.WRITE)
		if out == null:
			res["error"] = "cannot write %s" % out_dir.path_join(name)
			return res
		out.store_buffer(wav)
		out.close()
		res["files"].append(name)
		res["size"] = int(res["size"]) + wav.size()
		total += float(int(pcm["samples"])) / float(int(pcm["rate"]))
		i += 1
	res["ok"] = true
	res["streams"] = i
	res["seconds"] = total
	res["rate"] = int(tab["streams"][0]["rate"])
	return res


## Every `.hed` stream index of a folder, decoded from whichever bank in that folder holds all of
## its streams. `bio4str.hed` carries two tables — the 64 of `bio4bgm.sbb` and the 240 of
## `bio4evt.sbb` — and which is which is read off the ARAM addresses, not off the file names:
## a table whose streams do not all fit a bank belongs to another one.
static func import_pair_folder(folder: String, out_dir: String, only: int = 0) -> Dictionary:
	var res := {"ok": false, "error": "", "streams": 0, "files": [], "seconds": 0.0,
		"rate": 0, "size": 0, "banks": []}
	var dir := DirAccess.open(folder)
	if dir == null:
		res["error"] = "cannot open %s" % folder
		return res
	var names: PackedStringArray = dir.get_files()
	var banks: Array = []
	for f in names:
		if f.get_extension().to_lower() == "sbb":
			banks.append(f)
	var total := 0.0
	var tables := 0
	for f in names:
		if f.get_extension().to_lower() != "hed":
			continue
		var hed_path: String = folder.path_join(f)
		var hed: PackedByteArray = FileAccess.get_file_as_bytes(hed_path)
		if hed.is_empty():
			continue
		for ti in 2:
			var tab: Dictionary = stream_table(hed, ti)
			if not bool(tab.get("ok", false)):
				continue
			tables += 1
			for b in banks:
				var bank_path: String = folder.path_join(String(b))
				var bank: PackedByteArray = FileAccess.get_file_as_bytes(bank_path)
				if bank.is_empty():
					continue
				var fits := true
				for s in tab["streams"]:
					if int(s["aram"]) + int(s["size"]) > bank.size():
						fits = false
						break
				if not fits:
					continue
				var one: Dictionary = import_pair(hed_path, bank_path, out_dir, ti, only)
				if not bool(one.get("ok", false)):
					res["error"] = String(one.get("error", ""))
					return res
				res["streams"] = int(res["streams"]) + int(one["streams"])
				res["size"] = int(res["size"]) + int(one["size"])
				res["rate"] = int(one["rate"])
				total += float(one["seconds"])
				res["files"].append_array(one["files"])
				res["banks"].append("%s table %d -> %s" % [f, ti, String(b)])
				break
	res["ok"] = int(res["streams"]) > 0
	if not bool(res["ok"]) and String(res["error"]) == "":
		res["error"] = "no .hed table whose streams fit a bank in %s (%d table(s) seen)" % [
			folder.get_file(), tables]
	res["seconds"] = total
	return res
