extends RefCounted
## Screen and interface sounds: `ss/Cmn/title.snd`, `ss/Eng/title.snd` and their siblings.
##
## A `.snd` is not a CAPDSP stream and not a `doorse` pair either: it is one `cab6be20` block
## whose samples carry no 0x80 header. The block header is read the same way, but the numbers
## that follow are laid out differently from `doorse.dat`, so the reader is separate.
##
## Measured on both retail files of the debug build:
##   records      a run of 16-byte rows, each starting with a sample rate the game uses
##                (22050 / 32000 / 44100); the run ends at the first row that is not one
##   coefficients right after the run, 46 bytes per set, picked by `record[3] >> 16`
##   stream       the samples, at `size - sum(frames)`; the header's own `+0x44` and `+0x4C`
##                are two bytes short of it on title.snd (780374 against 780376), so the
##                start is computed from the frame count instead of trusted
##
## `title.snd` carries nine streams: the two halves of the title voice, an ambient drone,
## two short effects and a single interface hit, 42.67 s in total.
##
## Frames and the wav container come from `Re4Adpcm`.

const ADPCM := preload("res://re4/Re4Adpcm.gd")
const RATES := [22050, 32000, 44100]
const COEF_STRIDE := 46


static func frames(count: int) -> int:
	@warning_ignore("integer_division")
	return (count + 13) / 14 * 8


## {ok, error, records, coefs, stream, bytes} for one `.snd` file.
static func read_bank(d: PackedByteArray) -> Dictionary:
	var res := {"ok": false, "error": "", "records": [], "coefs": 0, "stream": 0, "bytes": 0}
	if d.size() < 0x800:
		res["error"] = "the file is too short to be a sound bank"
		return res
	var start := -1
	var n := 0
	var p := 0x40
	while p + 16 <= d.size():
		var rate := ADPCM.be32(d, p)
		var count := ADPCM.be32(d, p + 8)
		if RATES.has(rate) and count > 0:
			if start < 0:
				start = p
			n += 1
			p += 16
			continue
		if start >= 0:
			break
		p += 4
	if start < 0:
		res["error"] = "no record table in the block"
		return res
	var total := 0
	var records: Array = []
	for i in n:
		var e := start + i * 16
		var count := ADPCM.be32(d, e + 8)
		records.append({"rate": ADPCM.be32(d, e), "nibbles": ADPCM.be32(d, e + 4),
			"samples": count, "index": ADPCM.be32(d, e + 12) >> 16})
		total += frames(count)
	var coefs := start + n * 16
	var stream := d.size() - total
	if stream < coefs or stream + total != d.size():
		res["error"] = "the stream does not end at the file end: %#x + %d against %d" % [
			stream, total, d.size()]
		return res
	res["ok"] = true
	res["records"] = records
	res["coefs"] = coefs
	res["stream"] = stream
	res["bytes"] = total
	return res


static func coef_set(d: PackedByteArray, at: int, index: int) -> Array:
	var out: Array = []
	var base := at + index * COEF_STRIDE
	for i in 16:
		out.append(ADPCM.be16s(d, base + i * 2))
	return out


## The wav files of one `.snd`. `prefix` names them, `<prefix>_00.wav` and so on.
static func import_file(path: String, out_dir: String, prefix: String = "") -> Dictionary:
	var res := {"ok": false, "error": "", "streams": 0, "seconds": 0.0, "rate": 0, "files": []}
	if not FileAccess.file_exists(path):
		res["error"] = "no such file: " + path
		return res
	var d := FileAccess.get_file_as_bytes(path)
	var bank: Dictionary = read_bank(d)
	if not bool(bank.get("ok", false)):
		res["error"] = String(bank.get("error", "unknown"))
		return res
	var stem := prefix if prefix != "" else path.get_file().get_basename()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var total := 0
	var rate0 := 0
	var records: Array = bank["records"]
	for i in records.size():
		var r: Dictionary = records[i]
		var coefs: Array = coef_set(d, int(bank["coefs"]), int(r["index"]))
		@warning_ignore("integer_division")
		var start: int = int(bank["stream"]) + int(r["nibbles"]) / 2
		var pcm: Array = ADPCM.decode(d, start, int(r["samples"]), coefs)
		if pcm.is_empty():
			res["error"] = "stream %d of %s decodes to nothing" % [i, stem]
			return res
		var name := "%s_%02d.wav" % [stem, i]
		var f := FileAccess.open(out_dir.path_join(name), FileAccess.WRITE)
		f.store_buffer(ADPCM.wav(pcm, int(r["rate"])))
		f.close()
		res["files"].append(name)
		res["streams"] = int(res["streams"]) + 1
		total += pcm.size()
		rate0 = int(r["rate"])
	res["ok"] = true
	res["seconds"] = float(total) / float(rate0 if rate0 > 0 else 32000)
	res["rate"] = rate0
	return res


## Every `.snd` under `folder` (the `ss` tree), one prefix per folder and file stem.
static func import_folder(folder: String, out_dir: String) -> Dictionary:
	var res := {"ok": true, "error": "", "files": [], "streams": 0, "seconds": 0.0, "banks": 0}
	var dirs: Array = [folder]
	while not dirs.is_empty():
		var dir: String = dirs.pop_front()
		var da := DirAccess.open(dir)
		if da == null:
			continue
		for sub in da.get_directories():
			dirs.append(dir.path_join(sub))
		for f in da.get_files():
			if f.get_extension().to_lower() != "snd":
				continue
			var prefix := "%s_%s" % [dir.get_file(), f.get_basename()]
			var one: Dictionary = import_file(dir.path_join(f), out_dir, prefix)
			if not bool(one.get("ok", false)):
				res["error"] = "%s: %s" % [dir.path_join(f), String(one.get("error", ""))]
				res["ok"] = false
				return res
			res["files"].append_array(one["files"])
			res["streams"] = int(res["streams"]) + int(one["streams"])
			res["seconds"] = float(res["seconds"]) + float(one["seconds"])
			res["banks"] = int(res["banks"]) + 1
	return res
