extends RefCounted
## Door sounds out of `doorse.hed` + `doorse.dat`.
##
## The pair is not a stream bank: `doorse.dat` is a chain of `cab6be20` blocks, the same
## container the room `.dat` files use, and the sound is stored without any 0x80 CAPDSP
## header. `include/snd.h` names the pair `SndDoorTbl { u32 file_ofs; u32 num_ofs; }`, and
## `snd.cpp` reads it through `SndDoorSeLoad`: the first table lists the block offsets, the
## second the count and the door ids. `snd.cpp:1677` then picks the id from the room's own
## `"DSE"` chunk, so the numbers here are the `open_se` values a room refers to.
##
## Inside a block, at `+0x400`:
##   +0x40  offset of the entry table, from `+0x430`
##   +0x44  offset of the coefficient sets, from `+0x430`
##   +0x48  index of the last sample, so the count is this plus one
## An entry is 16 bytes: rate, data offset in nibbles, samples, flags (`0x10000` on the
## second half of an open/close pair). The samples of one block share the coefficient set
## at `+0x00` of the coefficient area: every other set decodes to 1-57 % clipped, measured
## on all eighteen samples of the retail file.
##
## Data starts at `+0x600`. The frames and the wav container come from `Re4Adpcm`.

const MM := 0.0
const ADPCM := preload("res://re4/Re4Adpcm.gd")


static func block_offsets(d: PackedByteArray) -> Array:
	var out: Array = []
	var p := 0
	while p + 4 <= d.size():
		if ADPCM.be32(d, p) == 0xCAB6BE20:
			if out.is_empty() or int(out[out.size() - 1]) != p:
				out.append(p)
			p += 0x400
		else:
			p += 4
	return out


## {rate, samples, offset_nibbles, flags} per sample of one block.
static func block_entries(d: PackedByteArray, at: int) -> Dictionary:
	var res := {"ok": false, "count": 0, "entries": [], "coefs": [], "stream": 0}
	if at + 0x600 > d.size():
		res["error"] = "block past the end"
		return res
	var last := ADPCM.be32(d, at + 0x448)
	if last < 0 or last > 15:
		res["error"] = "no sample count at %#x" % (at + 0x448)
		return res
	var tbl := at + 0x430 + ADPCM.be32(d, at + 0x440)
	var cof := at + 0x430 + ADPCM.be32(d, at + 0x444)
	var stream := at + 0x600
	var coefs: Array = []
	for i in 16:
		coefs.append(ADPCM.be16s(d, cof + i * 2))
	var entries: Array = []
	for i in last + 1:
		var e := tbl + i * 16
		var rate := ADPCM.be32(d, e)
		var nibs := ADPCM.be32(d, e + 4)
		var samples := ADPCM.be32(d, e + 8)
		if rate < 4000 or rate > 48000 or samples <= 0:
			res["error"] = "sample %d of the block at %#x is unreadable" % [i, at]
			return res
		@warning_ignore("integer_division")
		entries.append({"rate": rate, "nibbles": nibs, "samples": samples,
			"flags": ADPCM.be32(d, e + 12), "start": stream + nibs / 2})
	res["ok"] = true
	res["count"] = last + 1
	res["entries"] = entries
	res["coefs"] = coefs
	res["stream"] = stream
	return res


## Every door sound of one `doorse` pair. `out_dir` takes the wav files.
static func import_folder(folder: String, out_dir: String) -> Dictionary:
	var res := {"ok": false, "error": "", "streams": 0, "seconds": 0.0, "rate": 0,
		"files": [], "ids": []}
	var hed_path := folder.path_join("doorse.hed")
	var dat_path := folder.path_join("doorse.dat")
	if not FileAccess.file_exists(hed_path) or not FileAccess.file_exists(dat_path):
		res["error"] = "the folder needs both doorse.hed and doorse.dat"
		return res
	var hed := FileAccess.get_file_as_bytes(hed_path)
	var dat := FileAccess.get_file_as_bytes(dat_path)
	if hed.size() < 8:
		res["error"] = "doorse.hed is too short"
		return res
	var t1 := ADPCM.be32(hed, 0)
	var t2 := ADPCM.be32(hed, 4)
	var count := ADPCM.be16(hed, t2)
	if t2 <= t1 or count <= 0 or t2 + 2 + count * 2 > hed.size():
		res["error"] = "doorse.hed carries no id table"
		return res
	var ids: Array = []
	for i in count:
		ids.append(ADPCM.be16(hed, t2 + 2 + i * 2))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var total := 0
	var rate0 := 0
	for bi in count:
		var at := ADPCM.be32(hed, t1 + bi * 4)
		if at <= 0 or at + 0x600 > dat.size():
			continue
		var blk: Dictionary = block_entries(dat, at)
		if not bool(blk.get("ok", false)):
			res["error"] = "block %d (id %d): %s" % [bi, ids[bi], String(blk.get("error", ""))]
			return res
		var coefs: Array = blk["coefs"]
		var entries: Array = blk["entries"]
		for si in entries.size():
			var e: Dictionary = entries[si]
			# The count in the record is what the game plays. The frame past it holds encoder
			# padding: measured over all 18 streams of doorse, 0..12 samples, at most 298 of
			# 32767 at one slam and 0..28 everywhere else, so cutting at the count loses silence.
			var pcm: Array = ADPCM.decode(dat, int(e["start"]), int(e["samples"]), coefs)
			if pcm.is_empty():
				res["error"] = "block %d sample %d decodes to nothing" % [bi, si]
				return res
			var name := "door_%02d_%d.wav" % [int(ids[bi]), si]
			var f := FileAccess.open(out_dir.path_join(name), FileAccess.WRITE)
			f.store_buffer(ADPCM.wav(pcm, int(e["rate"])))
			f.close()
			res["files"].append(name)
			res["streams"] = int(res["streams"]) + 1
			total += pcm.size()
			rate0 = int(e["rate"])
	res["ok"] = true
	res["seconds"] = float(total) / float(rate0 if rate0 > 0 else 32000)
	res["rate"] = rate0
	res["ids"] = ids
	return res
