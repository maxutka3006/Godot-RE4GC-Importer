extends RefCounted
## MIDI sample banks out of `bio4midi.hed` + `bio4midi.dat`.
##
## These are the samples the game's sequencer plays, not streams: `include/dolphin/syn.h`
## names the two records, and both are read here exactly as the SDK lays them out.
##   WTSAMPLE (16 bytes): u16 format, u16 sampleRate, u32 offset, u32 length, u16 adpcmIndex
##   WTADPCM  (46 bytes): u16 a[8][2], u16 gain, u16 pred_scale, u16 yn1, u16 yn2,
##                        u16 loop_pred_scale, u16 loop_yn1, u16 loop_yn2
## The 46 is what a first pass got wrong: at a stride of 48 every set after the first is
## shifted by one coefficient and half the bank decodes to garbage.
##
## `snd_iss3.cpp:97-108` walks the same chain at runtime: the bank is `note >> 8`, the
## region picks the sample, and the ADPCM context is `WTADPCM + smp->adpcmIndex`.
##
## File layout:
##   .hed   u32 offsets of the banks; zero entries are holes and are skipped
##   .dat   `cab6be20` blocks, one per bank:
##            +0x24 info size      +0x2C info offset   (from the block start)
##            +0x44 stream size    +0x4C stream offset
##          inside info: +0x20 entry table, +0x24 coefficient table, both from info+16
##          an entry is `(rate, offset in nibbles, samples, adpcmIndex)`, a coefficient set
##          is 46 bytes and is picked by that index -- not by the entry's own number
##
## The frames and the wav container come from `Re4Adpcm`.

const BLOCK := 0xCAB6BE20
const ADPCM := preload("res://re4/Re4Adpcm.gd")


## The bank offsets. Index 0 is a real offset even when it is zero: the first bank starts
## at the head of the file, and dropping it loses thirteen records. Later zeros are holes.
static func bank_offsets(hed: PackedByteArray) -> Array:
	var out: Array = []
	@warning_ignore("integer_division")
	for i in hed.size() / 4:
		var v := ADPCM.be32(hed, i * 4)
		if i > 0 and v == 0:
			continue
		if out.is_empty() or int(out[out.size() - 1]) != v:
			out.append(v)
	return out


## {ok, entries, coefs, stream, count} for the block at `at`, all absolute file offsets.
static func block_layout(d: PackedByteArray, at: int) -> Dictionary:
	var res := {"ok": false, "error": "", "entries": 0, "coefs": 0, "stream": 0, "count": 0}
	if at < 0 or at + 0x50 > d.size() or ADPCM.be32(d, at) != BLOCK:
		res["error"] = "no block at %#x" % at
		return res
	var info := at + ADPCM.be32(d, at + 0x2C)
	var stream := at + ADPCM.be32(d, at + 0x4C)
	if info + 0x28 > d.size() or stream >= d.size():
		res["error"] = "block at %#x points outside the file" % at
		return res
	var entries := info + 16 + ADPCM.be32(d, info + 0x20)
	var coefs := info + 16 + ADPCM.be32(d, info + 0x24)
	if coefs <= entries or (coefs - entries) % 16 != 0:
		res["error"] = "block at %#x: the tables do not line up" % at
		return res
	@warning_ignore("integer_division")
	var count := (coefs - entries) / 16
	if count <= 0 or count > 4096:
		res["error"] = "block at %#x: %d entries" % [at, count]
		return res
	res["ok"] = true
	res["entries"] = entries
	res["coefs"] = coefs
	res["stream"] = stream
	res["count"] = count
	return res


## One 16-byte entry: {rate, offset, samples, index, start}.
static func entry(d: PackedByteArray, entries: int, stream: int, i: int) -> Dictionary:
	var e := entries + i * 16
	var samples := ADPCM.be32(d, e + 8)
	@warning_ignore("integer_division")
	return {"rate": ADPCM.be32(d, e), "nibbles": ADPCM.be32(d, e + 4), "samples": samples,
		"index": ADPCM.be16(d, e + 12), "start": stream + ADPCM.be32(d, e + 4) / 2}


## The sixteen coefficients of the set an entry names through `smp->adpcmIndex`.
static func coef_set(d: PackedByteArray, coefs: int, index: int) -> Array:
	var out: Array = []
	for i in 16:
		out.append(ADPCM.be16s(d, coefs + index * 46 + i * 2))
	return out


## Every sample of one `bio4midi` pair. `out_dir` takes the wav files.
static func import_folder(folder: String, out_dir: String) -> Dictionary:
	var res := {"ok": false, "error": "", "streams": 0, "seconds": 0.0, "rate": 0,
		"files": [], "banks": 0, "rates": []}
	var hed_path := folder.path_join("bio4midi.hed")
	var dat_path := folder.path_join("bio4midi.dat")
	if not FileAccess.file_exists(hed_path) or not FileAccess.file_exists(dat_path):
		res["error"] = "the folder needs both bio4midi.hed and bio4midi.dat"
		return res
	var hed := FileAccess.get_file_as_bytes(hed_path)
	var dat := FileAccess.get_file_as_bytes(dat_path)
	var offs := bank_offsets(hed)
	if offs.is_empty():
		res["error"] = "bio4midi.hed carries no offsets"
		return res
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var total := 0
	var rates: Array = []
	for bi in offs.size():
		var blk: Dictionary = block_layout(dat, int(offs[bi]))
		if not bool(blk.get("ok", false)):
			res["error"] = "bank %d: %s" % [bi, String(blk.get("error", ""))]
			return res
		var entries := int(blk["entries"])
		var coefs := int(blk["coefs"])
		var stream := int(blk["stream"])
		for si in int(blk["count"]):
			var e: Dictionary = entry(dat, entries, stream, si)
			var rate := int(e["rate"])
			var count := int(e["samples"])
			if rate < 8000 or rate > 48000 or count <= 0:
				continue
			var co := coef_set(dat, coefs, int(e["index"]))
			var pcm: Array = ADPCM.decode(dat, int(e["start"]), count, co)
			if pcm.is_empty():
				res["error"] = "bank %d entry %d decodes to nothing" % [bi, si]
				return res
			var name := "midi_b%02d_s%02d.wav" % [bi, si]
			var f := FileAccess.open(out_dir.path_join(name), FileAccess.WRITE)
			f.store_buffer(ADPCM.wav(pcm, rate))
			f.close()
			res["files"].append(name)
			res["streams"] = int(res["streams"]) + 1
			total += pcm.size()
			if not rates.has(rate):
				rates.append(rate)
	res["ok"] = true
	res["banks"] = offs.size()
	res["seconds"] = float(total) / 32000.0
	res["rates"] = rates
	res["rate"] = int(rates[0]) if not rates.is_empty() else 32000
	return res
