extends RefCounted
## The parts every sound reader shares: the big-endian fields, the DSP ADPCM frame decoder
## and the RIFF container.
##
## `Re4Door` and `Re4Midi` each carried their own copy of everything below, line for line,
## and every fix had to be made twice -- the coefficient stride first, the wav header after
## that. `Re4Sound` keeps its own channel reader, because its frames hold two channels with
## a state each, but it writes the same container through `to_wav`.
##
## A frame is 8 bytes: the header byte holds the predictor in the high nibble and the shift
## in the low one, then seven bytes of nibbles, fourteen samples per frame.


static func be32(d: PackedByteArray, p: int) -> int:
	if p < 0 or p + 4 > d.size():
		return 0
	return (d[p] << 24) | (d[p + 1] << 16) | (d[p + 2] << 8) | d[p + 3]


static func be16(d: PackedByteArray, p: int) -> int:
	if p < 0 or p + 2 > d.size():
		return 0
	return (d[p] << 8) | d[p + 1]


static func be16s(d: PackedByteArray, p: int) -> int:
	var v := be16(d, p)
	return v - 0x10000 if v > 0x7FFF else v


## Nibbles a sample of `count` samples needs: a frame is 14 samples in 16 nibbles, and the
## last frame keeps a header plus one byte even when it holds a single sample.
static func nibbles(count: int) -> int:
	@warning_ignore("integer_division")
	var whole := count / 14
	var rest := count % 14
	return whole * 16 + (rest + 2 if rest > 0 else 0)


## The samples of one entry, cut at `limit` when it is above zero. A predictor above 7 or a
## frame past the end stops the run: both mean the entry points outside its own data.
static func decode(d: PackedByteArray, start: int, samples: int, coefs: Array,
		limit: int = 0) -> Array:
	var out: Array = []
	if coefs.size() < 16:
		return out
	@warning_ignore("integer_division")
	var frames := samples / 14 + (1 if samples % 14 > 0 else 0)
	var h1 := 0
	var h2 := 0
	for f in frames:
		var p := start + f * 8
		if p + 8 > d.size():
			break
		var ps := d[p]
		var pred := (ps >> 4) & 0xF
		if pred > 7:
			break
		var scale := 1 << (ps & 0xF)
		var c1 := int(coefs[pred * 2])
		var c2 := int(coefs[pred * 2 + 1])
		for b in 7:
			var byte := d[p + 1 + b]
			for nib: int in [byte >> 4, byte & 0xF]:
				var s: int = (nib - 16) if nib > 7 else nib
				var v: int = ((s * scale) << 11) + c1 * h1 + c2 * h2 + 1024
				v >>= 11
				v = -32768 if v < -32768 else (32767 if v > 32767 else v)
				h2 = h1
				h1 = v
				out.append(v)
				if limit > 0 and out.size() >= limit:
					return out
				if out.size() >= samples:
					return out
	return out


## A mono 16-bit RIFF file. The chunk ids are literal ASCII: `encode_u32` writes them
## little-endian, which once produced "FFIR"/"EVAW"; and 0x20/0x22 hold the block align and
## the bits per sample, not the align value in both.
static func wav(samples: Array, rate: int) -> PackedByteArray:
	var n := samples.size() * 2
	var b := PackedByteArray()
	b.resize(44 + n)
	var riff := "RIFF".to_utf8_buffer()
	var fmt := "WAVEfmt ".to_utf8_buffer()
	for i in 4:
		b[i] = riff[i]
		b[8 + i] = fmt[i]
		b[12 + i] = fmt[4 + i]
		b[36 + i] = "data".to_utf8_buffer()[i]
	b[4] = (36 + n) & 0xFF
	b[5] = ((36 + n) >> 8) & 0xFF
	b[6] = ((36 + n) >> 16) & 0xFF
	b[7] = ((36 + n) >> 24) & 0xFF
	b[16] = 16
	b[20] = 1
	b[22] = 1
	for i in 4:
		b[24 + i] = (rate >> (i * 8)) & 0xFF
		b[28 + i] = ((rate * 2) >> (i * 8)) & 0xFF
		b[40 + i] = (n >> (i * 8)) & 0xFF
	b[32] = 2
	b[34] = 16
	for i in samples.size():
		var v := int(samples[i])
		b[44 + i * 2] = v & 0xFF
		b[45 + i * 2] = (v >> 8) & 0xFF
	return b
