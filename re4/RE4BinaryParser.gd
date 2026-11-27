@tool
## RE4BinaryParser — the binary foundation of the Resident Evil 4 (GameCube) importer, Godot 4.7/4.8.
##
## Ported field by field from the decompilation that ships the game's own symbols
## (github.com/adonis-singh/re4): tools/motion/yz2.py (src/game/yz2code.cpp and the yz2asm.cpp
## routines it documents), tools/drs.py and tools/motion/archive.py (the ハカセ container, the bare
## container bodies, the event blocks, the ETM / SMD nested archives) and tools/motion/modelbin.py
## with tools/motion/meshbin.py (ModelData, ModelDataHead, the blend table).
##
## Everything multi-byte is big-endian: the GameCube is a PowerPC. Nothing here guesses a layout.
##
##   var r := RE4BinaryParser.open_container("user://files/St1/r100.das")
##   if r.ok: for e in r.entries: print(e.tag, e.size)
##   var m := RE4BinaryParser.parse_bin_model(r.entries[11].data)
class_name RE4BinaryParser
extends RefCounted

# --- container constants (tools/drs.py) -------------------------------------------------------
const TABLE_SIZE := 0x400          # the record table area, the body starts right after it
const ALIGN := 0x20                # everything is 0x20-aligned
const FILL := 0xCD                 # the packer's uninitialised-buffer fill
const REC_END := 0xFFFFFFFF        # terminates the record table
const REC_EMPTY := 0xFFFFFFFE      # "no sound bank"
const ARC_INDEX_BASE := 4          # PL_ARC index = entry index + 4 (arc->ofs[0..3] are the header)

# --- yz2 constants (tools/motion/yz2.py) ------------------------------------------------------
const YZ2_N_MAIN := 0x500          # the main model: 0x400 literals + 0x100 dictionary runs
const YZ2_N_SIDE := 0x100          # the run-length model
const YZ2_CUM_TOTAL := 0x8000      # every cumulative table totals this
const YZ2_RING := 0x200            # 512-entry dictionary ring per context (byte value)
const MASK32 := 0xFFFFFFFF

# --- ModelData (include/model.h, tools/motion/meshbin.py) -------------------------------------
const MODEL_VERSION_NEW := 0x20030818
const MODEL_VERSION_OLD := 0x20010801
const EXT_TAG := {".fcv": "FCV", ".seq": "SEQ", ".bin": "BIN", ".tpl": "TPL",
		".eff": "EFF", ".mdt": "MDT", ".lit": "LIT", ".fcs": "FCS"}


# =============================================================================================
# Binary streaming: big-endian reads on a PackedByteArray with an optional cursor (Reader)
# =============================================================================================
static func align_up(n: int, a: int = ALIGN) -> int:
	return (n + a - 1) & ~(a - 1)

static func be_u8(d: PackedByteArray, p: int) -> int:
	return d[p] if p >= 0 and p < d.size() else 0

static func be_u16(d: PackedByteArray, p: int) -> int:
	return (d[p] << 8) | d[p + 1]

static func be_u32(d: PackedByteArray, p: int) -> int:
	return (d[p] << 24) | (d[p + 1] << 16) | (d[p + 2] << 8) | d[p + 3]

static func be_s32(d: PackedByteArray, p: int) -> int:
	var v: int = be_u32(d, p)
	return v - 0x100000000 if v & 0x80000000 else v

## f32 through the IEEE-754 bit pattern: PackedByteArray.decode_float is little-endian only.
static func be_f32(d: PackedByteArray, p: int) -> float:
	var b := PackedByteArray()
	b.resize(4)
	b[0] = d[p + 3]
	b[1] = d[p + 2]
	b[2] = d[p + 1]
	b[3] = d[p]
	return b.decode_float(0)

static func be_vec3(d: PackedByteArray, p: int) -> Vector3:
	return Vector3(be_f32(d, p), be_f32(d, p + 4), be_f32(d, p + 8))

## Model-space millimetres from the fixed-point units of a model (GXSetVtxAttrFmt frac = shift).
static func fixed_to_mm(value: int, shift: int) -> float:
	return float(value) / float(1 << shift)


## A forward reader over one buffer: the cursor the section parsers walk.
class Reader:
	var d: PackedByteArray
	var pos: int = 0

	func _init(data: PackedByteArray, start: int = 0) -> void:
		d = data
		pos = start

	func left() -> int:
		return d.size() - pos

	func eof() -> bool:
		return pos >= d.size()

	func seek(p: int) -> void:
		pos = p

	func skip(n: int) -> void:
		pos += n

	func align() -> void:
		pos = (pos + 31) & ~31

	# The reads are written out here: an inner class cannot name the script's class_name, and a
	# call per field costs more than the four shifts it saves.
	func u8() -> int:
		var v: int = d[pos]
		pos += 1
		return v

	func u16() -> int:
		var v: int = (d[pos] << 8) | d[pos + 1]
		pos += 2
		return v

	func u32() -> int:
		var v: int = (d[pos] << 24) | (d[pos + 1] << 16) | (d[pos + 2] << 8) | d[pos + 3]
		pos += 4
		return v

	func s32() -> int:
		var v: int = u32()
		return v - 0x100000000 if v & 0x80000000 else v

	func f32() -> float:
		var b := PackedByteArray()
		b.resize(4)
		b[0] = d[pos + 3]
		b[1] = d[pos + 2]
		b[2] = d[pos + 1]
		b[3] = d[pos]
		pos += 4
		return b.decode_float(0)

	func vec3() -> Vector3:
		var v := Vector3(f32(), f32(), f32())
		return v

	func bytes(n: int) -> PackedByteArray:
		var v: PackedByteArray = d.slice(pos, mini(pos + n, d.size()))
		pos += n
		return v

	## A 0x00-terminated ASCII / Shift-JIS field (the names in events and ETM archives).
	func name(n: int) -> String:
		var e: int = pos
		var lim: int = mini(pos + n, d.size())
		while e < lim and d[e] != 0:
			e += 1
		var v: String = d.slice(pos, e).get_string_from_ascii()
		pos += n
		return v


# =============================================================================================
# Capcom yz2: an adaptive range coder over two models, fed by a 256-context LZ dictionary
# =============================================================================================
#
# Stream (Yz2DecodeSet): the text header "<packed hex><any one byte><unpacked hex>", then the
# coded bytes at the next 0x20 boundary. The loop runs until `unpacked` bytes exist.
# Symbol s >= 0x400 is the literal s & 0xFF; s < 0x400 is a dictionary run: the context is the
# last byte entered into the dictionary, the ring slot is (s + cnt) & 0x1FF (0x1FF = newest), the
# source pointer comes from the slot, and for s <= 0x1FF the length comes from the side model
# (t > 2: t - 1 bytes, t == 2: 16-bit BE, t == 1: 24-bit, t == 0: 32-bit, all minus one).
# After every run yz2Decode_dic_set enters it under the byte that preceded it.

class Yz2Model:
	var n: int
	var freq: PackedInt32Array      # the adaptive counts
	var cum_f: PackedInt32Array     # the coder's scaled frequencies
	var cum_s: PackedInt32Array     # the coder's cumulative starts
	var total: int
	var bits: int
	var rng: int

	func _init(count: int) -> void:
		n = count
		freq = PackedInt32Array()
		cum_f = PackedInt32Array()
		cum_s = PackedInt32Array()
		freq.resize(count)
		cum_f.resize(count)
		cum_s.resize(count)
		# MODEL_SETUP: 0x8000 counts dealt round-robin over the symbols
		@warning_ignore("integer_division")
		var base: int = 0x8000 / count
		var extra: int = 0x8000 % count
		var run: int = 0
		for i in count:
			var v: int = base + (1 if i < extra else 0)
			freq[i] = 1
			cum_f[i] = v
			cum_s[i] = run
			run += v
		# FREQ_RESET
		total = count
		bits = 0
		while true:
			bits += 1
			if bits > 14:
				break
			if count < (1 << bits):
				break
		rng = 1 << bits

	## The model rebuild of .L_801D415C / .L_801D41BC: rescale on the first, halve on the second.
	func rescale() -> void:
		var sh: int = 15 - bits
		var run: int = 0
		for i in n:
			var v: int = freq[i] << sh
			cum_s[i] = run
			run += v
			cum_f[i] = v
		bits += 1
		rng = 1 << bits

	func halve() -> void:
		var run: int = 0
		var sum: int = 0
		for i in n:
			var v: int = freq[i]
			cum_f[i] = v
			cum_s[i] = run
			run += v
			if v > 1:
				v >>= 1
				freq[i] = v
			sum += v
		total = sum

	## The symbol whose cumulative slot holds `value` (bisect_right on the starts, minus one).
	func find(value: int) -> int:
		var lo: int = 0
		var hi: int = n - 1
		while lo < hi:
			var mid: int = (lo + hi + 1) >> 1
			if cum_s[mid] <= value:
				lo = mid
			else:
				hi = mid - 1
		return lo


class Yz2Decoder:
	var d: PackedByteArray
	var pos: int
	var r: int          # the range register, primed 0x80
	var c: int          # the code register, primed with the first coded byte
	var error: String = ""

	func _init(data: PackedByteArray, start: int) -> void:
		d = data
		r = 0x80
		pos = start
		c = at(start)
		pos = start + 1

	func at(p: int) -> int:
		if p < 0 or p >= d.size():
			error = "yz2: read past the end at %x" % p
			return 0
		return d[p]

	func sym(m: Yz2Model) -> int:
		# renormalise (.L_801D4000 / .L_801D402C)
		if r <= 0x800000:
			if r > 0x8000:
				c = ((c << 8) | at(pos)) & 0xFFFFFFFF
				r = (r << 8) & 0xFFFFFFFF
				pos += 1
			elif r > 0x80:
				c = ((c << 16) | (at(pos) << 8) | at(pos + 1)) & 0xFFFFFFFF
				r = (r << 16) & 0xFFFFFFFF
				pos += 2
			else:
				c = ((c << 24) | (at(pos) << 16) | (at(pos + 1) << 8) | at(pos + 2)) & 0xFFFFFFFF
				r = (r << 24) & 0xFFFFFFFF
				pos += 3
		var step: int = r >> 14
		if step == 0:
			error = "yz2: zero step at %x" % pos
			return 0
		@warning_ignore("integer_division")
		var value: int = c / step
		if value >= 0x8000:
			error = "yz2: coder value %x outside the cumulative table at %x" % [value, pos]
			return 0
		var s: int = m.find(value)
		c = (c - step * m.cum_s[s]) & 0xFFFFFFFF
		r = (step * m.cum_f[s]) >> 1
		# .L_801D40D0 tail: count the symbol, then rebuild when the model outgrew its range
		m.freq[s] += 1
		m.total += 1
		if m.bits <= 14:
			if m.total == m.rng:
				m.rescale()
		elif m.total > 0x7FFF:
			m.halve()
		return s


## (packed, unpacked, coded-stream offset) of the yz2 stream at d[base]; ok = false when there is
## no header (a raw container body begins with the entry count, whose zero bytes match neither).
static func yz2_header(d: PackedByteArray, base: int = 0) -> Dictionary:
	var p: int = base
	while p < d.size() and _is_space(d[p]):
		p += 1
	var h1: int = p
	var packed_size: int = 0
	while p < d.size() and _is_hex(d[p]):
		packed_size = packed_size * 16 + _hex_val(d[p])
		p += 1
	if p == h1 or p >= d.size():
		return {"ok": false, "error": "yz2: no header"}
	p += 1                              # the separator: a tab on the disc
	while p < d.size() and _is_space(d[p]):
		p += 1
	var h2: int = p
	var unpacked: int = 0
	while p < d.size() and _is_hex(d[p]):
		unpacked = unpacked * 16 + _hex_val(d[p])
		p += 1
	if p == h2:
		return {"ok": false, "error": "yz2: no unpacked size"}
	return {"ok": true, "packed": packed_size, "unpacked": unpacked,
			"start": (p + 0x20) & ~0x1F}

static func is_yz2(d: PackedByteArray, base: int = 0) -> bool:
	if base + 4 > d.size():
		return false
	var p: int = base
	while p < d.size() and p < base + 32 and _is_space(d[p]):
		p += 1
	var h: int = p
	while p < d.size() and p < base + 32 and _is_hex(d[p]):
		p += 1
	if p == h or p >= d.size() or p >= base + 32:
		return false
	p += 1
	while p < d.size() and p < base + 32 and _is_space(d[p]):
		p += 1
	h = p
	while p < d.size() and p < base + 32 and _is_hex(d[p]):
		p += 1
	return p > h

static func _is_hex(ch: int) -> bool:
	return (ch >= 0x30 and ch <= 0x39) or (ch >= 0x41 and ch <= 0x46) or (ch >= 0x61 and ch <= 0x66)

static func _hex_val(ch: int) -> int:
	if ch <= 0x39:
		return ch - 0x30
	return (ch | 0x20) - 0x61 + 10

static func _is_space(ch: int) -> bool:
	return ch == 0x20 or ch == 0x09 or ch == 0x0A or ch == 0x0D

## Decompresses the yz2 stream at d[base].
## Returns {ok, data, packed, unpacked, used, error}; `used` is what the coder actually read.
static func yz2_decode(d: PackedByteArray, base: int = 0) -> Dictionary:
	var hdr: Dictionary = yz2_header(d, base)
	if not hdr.ok:
		return hdr
	var unpacked: int = hdr.unpacked
	var start: int = hdr.start
	if start >= d.size():
		return {"ok": false, "error": "yz2: coded stream at %x is past the end (%x)" % [start, d.size()]}
	if unpacked <= 0 or unpacked > 0x4000000:
		return {"ok": false, "error": "yz2: unpacked size %x is out of range" % unpacked}

	var out := PackedByteArray()
	out.resize(unpacked)
	var dec := Yz2Decoder.new(d, start)
	var main := Yz2Model.new(0x500)
	var side := Yz2Model.new(0x100)

	# 256 contexts x 512-entry rings; -1 marks a slot never written (the game's table is zeroed,
	# a reference to an unwritten slot would copy from address 0, so fail instead)
	var dic_ptr := PackedInt32Array()
	dic_ptr.resize(256 * 0x200)
	dic_ptr.fill(-1)
	var dic_len := PackedInt32Array()
	dic_len.resize(256 * 0x200)
	var dic_cnt := PackedInt32Array()
	dic_cnt.resize(256)

	var o: int = 0          # r20: output position
	var scan: int = 0       # r21: the dictionary scan pointer
	var length: int = 1
	while o < unpacked:
		var s: int = dec.sym(main)
		if dec.error != "":
			return {"ok": false, "error": dec.error}
		length = 1
		if s > 0x3FF:
			out[o] = s & 0xFF
			o += 1
		else:
			var ctx: int = out[scan]
			var ebase: int = ctx << 9
			var slot: int = (s + dic_cnt[ctx]) & 0x1FF
			var src: int = dic_ptr[ebase + slot]
			if s > 0x1FF:
				length = dic_len[ebase + slot]
			else:
				var t: int = dec.sym(side)
				if dec.error != "":
					return {"ok": false, "error": dec.error}
				if t > 2:
					length = t
				elif t == 2:
					length = (dec.sym(side) << 8) | dec.sym(side)
				elif t == 1:
					length = (dec.sym(side) << 16) | (dec.sym(side) << 8) | dec.sym(side)
				else:
					length = (dec.sym(side) << 24) | (dec.sym(side) << 16) | (dec.sym(side) << 8) | dec.sym(side)
				if dec.error != "":
					return {"ok": false, "error": dec.error}
				length -= 1
			if length <= 0 or src < 0:
				return {"ok": false, "error": "yz2: run of %d from slot %d of context %x (%s) at output %x"
						% [length, slot, ctx, "never written" if src < 0 else "empty", o]}
			if o + length > unpacked:
				return {"ok": false, "error": "yz2: run of %d at output %x passes the end %x"
						% [length, o, unpacked]}
			# yz2Decode_str_trans_loop copies byte by byte; a run may overlap its own output
			for k in length:
				out[o + k] = out[src + k]
			o += length
		# yz2Decode_dic_set: enter the run under the byte that preceded it
		var last: int = o - 1
		if scan < last:
			var cctx: int = out[scan]
			var cnt: int = dic_cnt[cctx]
			dic_ptr[(cctx << 9) + cnt] = scan + 1
			dic_len[(cctx << 9) + cnt] = length
			dic_cnt[cctx] = (cnt + 1) & 0x1FF
			scan = last
	return {"ok": true, "data": out, "packed": hdr.packed, "unpacked": unpacked,
			"used": dec.pos - start}


# =============================================================================================
# Containers: ハカセ (.drs / .das), bare body (.dat), event (.evd), and the nested ETM / SMD
# =============================================================================================

## The record table of a ハカセ container: sig[0x20] then 32-byte records {type, size, 0, offset,
## p0, p1, 0, 0}, terminated by type 0xFFFFFFFF, zero up to 0x400.
static func read_records(d: PackedByteArray, base: int = 0) -> Dictionary:
	if d.size() < base + TABLE_SIZE:
		return {"ok": false, "error": "hakase: %x bytes is shorter than the 0x400 table" % d.size()}
	var sig: PackedByteArray = d.slice(base, base + 0x20)
	var recs: Array = []
	var o: int = base + 0x20
	while o + 32 <= base + TABLE_SIZE:
		var ty: int = be_u32(d, o)
		if ty == REC_END:
			break
		recs.append([ty, be_u32(d, o + 4), be_u32(d, o + 8), be_u32(d, o + 12),
				be_u32(d, o + 16), be_u32(d, o + 20), be_u32(d, o + 24), be_u32(d, o + 28)])
		o += 32
	if recs.is_empty():
		return {"ok": false, "error": "hakase: no records"}
	return {"ok": true, "sig": sig, "records": recs}

## A container body: u32 count, rel_offset, 0, 0; u32 offsets[count]; char tags[count][4].
## `body_end` is where the last entry stops (the REL start, or the padded body size).
static func parse_body(d: PackedByteArray, body_end: int = -1) -> Dictionary:
	var end_of_body: int = d.size() if body_end < 0 else mini(body_end, d.size())
	if d.size() < 16:
		return {"ok": false, "error": "body: %x bytes is shorter than the header" % d.size()}
	var count: int = be_u32(d, 0)
	var rel_offset: int = be_u32(d, 4)
	if be_u32(d, 8) != 0 or be_u32(d, 12) != 0:
		return {"ok": false, "error": "body: header words 2 and 3 are not zero"}
	if count < 1 or count > 0x1000:
		return {"ok": false, "error": "body: entry count %x is out of range" % count}
	var hdr_end: int = 16 + 8 * count
	if hdr_end > d.size():
		return {"ok": false, "error": "body: %x entries do not fit" % count}
	var offsets := PackedInt32Array()
	offsets.resize(count)
	for i in count:
		offsets[i] = be_u32(d, 16 + 4 * i)
	if offsets[0] != align_up(hdr_end):
		return {"ok": false, "error": "body: first entry at %x, header ends at %x"
				% [offsets[0], align_up(hdr_end)]}
	var items: Array = []
	for i in count:
		var stop: int = offsets[i + 1] if i + 1 < count else end_of_body
		if offsets[i] % ALIGN != 0 or stop < offsets[i] or stop > d.size():
			return {"ok": false, "error": "body: entry %d spans %x..%x of %x"
					% [i, offsets[i], stop, d.size()]}
		var tag: String = _ascii_z(d, 16 + 4 * count + 4 * i, 4)
		items.append({"index": i, "tag": tag, "offset": offsets[i],
				"data": d.slice(offsets[i], stop), "label": ""})
	return {"ok": true, "items": items, "rel_offset": rel_offset, "count": count}

## An event block: "event" header, then nBin bins of 0x40 bytes {char name[0x30]; u32 ofs, size}.
static func parse_event(d: PackedByteArray) -> Dictionary:
	if d.size() < 0x50 or d.slice(0, 5).get_string_from_ascii() != "event":
		return {"ok": false, "error": "evd: no 'event' header"}
	var n_bin: int = be_s32(d, 0x48)
	var bin_ofs: int = be_u32(d, 0x4C)
	if n_bin < 0 or n_bin > 0x4000 or bin_ofs + 0x40 * n_bin > d.size():
		return {"ok": false, "error": "evd: %d bins at %x do not fit" % [n_bin, bin_ofs]}
	var items: Array = []
	var end: int = 0
	for i in n_bin:
		var e: int = bin_ofs + 0x40 * i
		var name := _ascii_z(d, e, 0x30)
		var ofs: int = be_u32(d, e + 0x30)
		var size: int = be_u32(d, e + 0x34)
		if ofs < end or ofs + size > d.size():
			return {"ok": false, "error": "evd: bin %d '%s' spans %x+%x of %x"
					% [i, name, ofs, size, d.size()]}
		end = ofs + size
		items.append({"index": i, "tag": _ext_tag(name), "offset": ofs, "label": name,
				"data": d.slice(ofs, ofs + size)})
	return {"ok": true, "items": items, "count": n_bin}

## A room ETM entry (EtcArc): u32 num at 0, files from 0x20, each {u32 size; pad; char name[0x20]
## at 0x20; data at 0x40}.
static func parse_etm(d: PackedByteArray) -> Dictionary:
	if d.size() < 0x40:
		return {"ok": false, "error": "ETM: %x bytes is too short" % d.size()}
	var num: int = be_u32(d, 0)
	var p: int = 0x20
	var items: Array = []
	for i in num:
		if p + 0x40 > d.size():
			return {"ok": false, "error": "ETM: file %d header at %x is past the end" % [i, p]}
		var size: int = be_u32(d, p)
		var name := _ascii_z(d, p + 0x20, 0x20)
		if size < 0x40 or p + size > d.size() or size % ALIGN != 0:
			return {"ok": false, "error": "ETM: record '%s' size %x at %x of %x"
					% [name, size, p, d.size()]}
		items.append({"index": i, "tag": _ext_tag(name), "offset": p, "label": name,
				"data": d.slice(p + 0x40, p + size)})
		p += size
	if p != d.size():
		return {"ok": false, "error": "ETM: files end at %x, entry is %x" % [p, d.size()]}
	return {"ok": true, "items": items, "count": num}

## The motion table of a room SMD entry (cSmd::getMotPtr): u32 offsets from MotTblOfs, the table
## runs up to its first entry. Empty on both discs.
static func parse_smd_motions(d: PackedByteArray) -> Dictionary:
	if d.size() < 16:
		return {"ok": false, "error": "SMD: %x bytes is too short" % d.size()}
	var mot_ofs: int = be_u32(d, 12)
	if mot_ofs > d.size():
		return {"ok": false, "error": "SMD: motion table at %x beyond %x" % [mot_ofs, d.size()]}
	if mot_ofs == d.size():
		return {"ok": true, "motions": []}
	var first: int = be_u32(d, mot_ofs)
	@warning_ignore("integer_division")
	var num: int = first / 4
	if mot_ofs + 4 * num > d.size():
		return {"ok": false, "error": "SMD: %d motion offsets at %x do not fit" % [num, mot_ofs]}
	var motions: Array = []
	for k in num:
		var a: int = mot_ofs + be_u32(d, mot_ofs + 4 * k)
		var b: int = mot_ofs + be_u32(d, mot_ofs + 4 * (k + 1)) if k + 1 < num else d.size()
		motions.append(d.slice(a, b))
	return {"ok": true, "motions": motions}

## Reads a container file and returns {ok, kind, entries, info, error}.
## Entry: {index, tag, label, sub, arc_no, offset, data, size}.
static func open_container(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "no such file: " + path}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "error": "cannot open %s (%d)" % [path, FileAccess.get_open_error()]}
	var d: PackedByteArray = f.get_buffer(f.get_length())
	f.close()
	return parse_container(d, path.get_file())

static func parse_container(d: PackedByteArray, file_name: String) -> Dictionary:
	var ext: String = file_name.get_extension().to_lower()
	match ext:
		"drs", "das":
			return _parse_hakase(d, file_name)
		"dat":
			var body: Dictionary = parse_body(d)
			if not body.ok:
				return body
			var entries: Array = _finish_entries(body.items, file_name)
			return {"ok": true, "kind": "body", "entries": entries,
					"info": {"compressed": false, "packed": d.size(), "unpacked": d.size(), "used": d.size()}}
		"evd":
			var ev: Dictionary = parse_event(d)
			if not ev.ok:
				return ev
			var entries: Array = _finish_entries(ev.items, file_name)
			return {"ok": true, "kind": "evd", "entries": entries,
					"info": {"compressed": is_yz2(d), "packed": d.size(), "unpacked": d.size(), "used": d.size()}}
		_:
			return {"ok": false, "error": "%s: not an archive (.drs / .das / .dat / .evd)" % file_name}

static func _parse_hakase(d: PackedByteArray, file_name: String) -> Dictionary:
	var table: Dictionary = read_records(d)
	if not table.ok:
		return table
	var recs: Array = table.records
	if recs.size() < 2:
		return {"ok": false, "error": "%s: %d records, expected the body and the sound bank"
				% [file_name, recs.size()]}
	var body_rec: Array = recs[0]
	if body_rec[0] != 0 or body_rec[2] != 0 or body_rec[3] != TABLE_SIZE:
		return {"ok": false, "error": "%s: unexpected body record %s" % [file_name, str(body_rec)]}
	var body_end: int = TABLE_SIZE + int(body_rec[1])
	if body_end > d.size():
		return {"ok": false, "error": "%s: body record ends at %x, file is %x"
				% [file_name, body_end, d.size()]}
	var raw: PackedByteArray = d.slice(TABLE_SIZE, body_end)
	var info: Dictionary
	var body: PackedByteArray
	if is_yz2(raw, 0):
		var r: Dictionary = yz2_decode(raw, 0)
		if not r.ok:
			return r
		body = r.data
		info = {"compressed": true, "packed": r.packed, "unpacked": body.size(), "used": r.used}
	else:
		body = raw
		info = {"compressed": false, "packed": body.size(), "unpacked": body.size(), "used": body.size()}
	var padded: int = align_up(body.size())
	if padded != body.size():
		body.resize(padded)
	var parsed: Dictionary = parse_body(body)
	if not parsed.ok:
		return parsed
	var entries: Array = _finish_entries(parsed.items, file_name)
	return {"ok": true, "kind": "hakase", "entries": entries, "info": info,
			"signature": table.sig.get_string_from_ascii()}

static func _finish_entries(items: Array, file_name: String) -> Array:
	var out: Array = []
	for it in items:
		var e: Dictionary = it.duplicate()
		e["archive"] = file_name
		e["sub"] = ""
		e["arc_no"] = ARC_INDEX_BASE + int(e.index)
		e["size"] = (e.data as PackedByteArray).size()
		out.append(e)
	return out

static func _ext_tag(name: String) -> String:
	var ext: String = ("." + name.get_extension().to_lower()) if name.get_extension() != "" else ""
	return EXT_TAG.get(ext, "")

static func _ascii_z(d: PackedByteArray, p: int, n: int) -> String:
	var e: int = p
	var lim: int = mini(p + n, d.size())
	while e < lim and d[e] != 0:
		e += 1
	return d.slice(p, e).get_string_from_ascii()


# =============================================================================================
# ModelData / ModelDataHead (.bin "BIN" entries, game/model.cpp)
# =============================================================================================
#
#  0x00 u32 pHead        0x19 u8  nParts      0x28 u8  shift        0x38 u16 nVtx
#  0x04 u32 0            0x1A u16 displistNum  0x29 u8  pad          0x3A u16 nNrm
#  0x08 u32 x8           0x1C u32 pParts      0x2A u16 weightExtNum 0x3C u32 version
#  0x0C u32 pClr         0x20 u32 flags       0x2C u32 shapeOfs     0x40 u32 blendTbl
#  0x10 u32 pTex         0x24 u32 nTex        0x30 u32 vtxOrig      0x44 u32 flipTbl
#  0x14 u32 pWeight      0x34 u32 nrmOrig
# pHead points at nParts records of 16 bytes: u8 partsNo, u8 parentNo (0xFF = the model),
# u8 x2, u8 x3, Vec3 center = the rest position relative to the parent.

## {ok, version, n_parts, shift, scale, frac, flags, n_tex, n_vtx, n_nrm, parts, children, roots,
##  blend, offsets, error}. `parts[i]` = {no, parent, attach, x2, x3, pos}.
static func parse_bin_model(d: PackedByteArray) -> Dictionary:
	if d.size() < 0x48:
		return {"ok": false, "error": "model: %x bytes is shorter than the 0x48 header" % d.size()}
	var p_head: int = be_u32(d, 0)
	if p_head & 0x80000000:
		return {"ok": false, "error": "model: header is relocated (memory image), expected file offsets"}
	var n_parts: int = d[0x19]
	var version: int = be_u32(d, 0x3C)
	var shift: int = d[0x28]
	var flags: int = be_u32(d, 0x20)
	if p_head + 16 * n_parts > d.size():
		return {"ok": false, "error": "model: %d parts at %x do not fit in %x"
				% [n_parts, p_head, d.size()]}
	var parts: Array = []
	var children: Array = []
	var roots: Array = []
	for i in n_parts:
		children.append([])
	for i in n_parts:
		var r: int = p_head + 16 * i
		var pn: int = d[r]
		var par: int = d[r + 1]
		var parent: int = -1 if par > 0xFE else par
		parts.append({"no": i, "parent": parent, "attach": pn, "x2": d[r + 2], "x3": d[r + 3],
				"pos": be_vec3(d, r + 4)})
		if parent < 0:
			roots.append(i)
		elif parent < n_parts:
			children[parent].append(i)
	# parents must precede their children: partsWorldCalc walks the list once, in order
	for p in parts:
		if p.parent >= p.no:
			return {"ok": false, "error": "model: part %d has parent %d later in the list"
					% [p.no, p.parent]}
	var blend: Array = []
	if version == MODEL_VERSION_NEW:
		var bt: int = be_u32(d, 0x40)
		if bt != 0 and bt + 4 <= d.size():
			var cnt: int = be_s32(d, bt)
			if cnt > 0 and bt + 4 + 8 * cnt <= d.size():
				for i in cnt:
					var o: int = bt + 4 + 8 * i
					blend.append({"dst": be_u16(d, o), "a": be_u16(d, o + 2),
							"c": be_u16(d, o + 4), "percent": be_u16(d, o + 6)})
	return {"ok": true, "version": version, "n_parts": n_parts, "shift": shift,
			"scale": 1.0 / float(1 << shift), "frac": shift, "flags": flags,
			"n_tex": be_u32(d, 0x24), "n_vtx": be_u16(d, 0x38), "n_nrm": be_u16(d, 0x3A),
			"n_displists": be_u16(d, 0x1A), "weight_palette_num": d[0x18],
			"weight_ext_num": be_u16(d, 0x2A),
			"parts": parts, "children": children, "roots": roots, "blend": blend,
			"offsets": {"p_head": p_head, "p_clr": be_u32(d, 0x0C), "p_tex": be_u32(d, 0x10),
					"p_weight": be_u32(d, 0x14), "p_parts": be_u32(d, 0x1C),
					"shape_ofs": be_u32(d, 0x2C), "vtx_orig": be_u32(d, 0x30),
					"nrm_orig": be_u32(d, 0x34), "blend_tbl": be_u32(d, 0x40),
					"flip_tbl": be_u32(d, 0x44)}}
