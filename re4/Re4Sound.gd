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
	var size: int = nib / 2 * 2 if bool(shd.get("stereo", false)) else nib / 2
	if size % BUFF_ONE != 0:
		size = (size / BUFF_ONE + 1) * BUFF_ONE
	return size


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
	var size: int = data_size(shd)
	var have: int = d.size() - at - HEADER_SIZE
	if have < size:
		size = have
	size -= size % BUFF_ONE
	if size <= 0:
		res["error"] = "no whole 0x8000 block after the header"
		return res
	var stereo: bool = bool(shd["stereo"])
	var block: int = BUFF_SIZE if stereo else BUFF_ONE
	var left := PackedInt32Array()
	var right := PackedInt32Array()
	var l1 := 0
	var l2 := 0
	var r1 := 0
	var r2 := 0
	var off: int = at + HEADER_SIZE
	var stop: int = off + size
	while off < stop:
		var cl: Dictionary = _decode_channel(d.slice(off, off + block), shd["coef_l"], l1, l2)
		left.append_array(cl["samples"])
		l1 = int(cl["yn1"])
		l2 = int(cl["yn2"])
		if stereo:
			var cr: Dictionary = _decode_channel(d.slice(off + block, off + BUFF_ONE), shd["coef_r"], r1, r2)
			right.append_array(cr["samples"])
			r1 = int(cr["yn1"])
			r2 = int(cr["yn2"])
		off += BUFF_ONE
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


## Every stream in a bank. A bank keeps no names and no table that we can read without the
## .hed, so a stream is found by trying each word-aligned offset for a header that is
## self-consistent (flag, rate, and samples against nibbles) and whose declared length lands on
## another such header or on the end of the file.
static func scan(d: PackedByteArray) -> Dictionary:
	var found: Array = []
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
		var size: int = data_size(shd)
		var end: int = off + HEADER_SIZE + size
		if end > d.size():
			off += 4
			continue
		if end != d.size() and not bool(read_shd(d, end).get("ok", false)):
			off += 4
			continue
		found.append({"offset": off, "size": size, "rate": int(shd["rate"]),
			"stereo": bool(shd["stereo"]), "samples": int(shd["samples"]),
			"seconds": float(shd["samples"]) / float(shd["rate"])})
		off = end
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
	if bool(whole.get("ok", false)) and HEADER_SIZE + data_size(whole) >= d.size() - 0x100:
		# a single stream: the file is the header and its blocks
		streams.append({"offset": 0, "size": data_size(whole), "rate": int(whole["rate"]),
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
