@tool
class_name StageLoader
extends RefCounted
## Stage loader for the Resident Evil 4 (GameCube) importer, Godot 4.7/4.8: step 2.
##
## Reads a room the way the game does (src/game/scroll.cpp, src/game/block.cpp, src/game/stage.cpp):
##   * the room archive (files/St*/rNNN.das) through RE4BinaryParser -- the block link file `BLK`,
##     the block model sets `SMD`, the scroll extras `SMX`, the textures `TPL`, the effect data `EFF`;
##   * the per-block model files "files/St*/rNNN_NN.dat" (bare container bodies, one `SMD` each) --
##     include/scroll.h cSmd: version, flag, nModel, the bin/tpl/motion offset tables and the
##     cSmdWork placement records (position, angles, scale, which bin / tpl / motion to use);
##   * the `BIN` entries referenced by those records are ModelData files: they are parsed here only
##     far enough to prove that the offsets are right (the mesh itself is step 3).
##
## Addressing, straight out of scroll.cpp: a bin / tpl / motion id is an index into a table of u32
## offsets *relative to that table's own address* (cSmd::getBinPtr: `tbl + ((u32*) tbl)[id]`), and the
## tables hold at least max(id) + 1 entries, so the count comes from the records, not the file.
## A record with flags bit 0x10 takes its bin (and tpl) from the common SMD, bit 0x40 takes its
## motion from it, so its own ids are then only a hint and the bin table of this block is not read.

const P = preload("res://re4/RE4BinaryParser.gd")

const WORK_SIZE := 0x48          ## cSmdWork: 0x44 bytes plus the u32 `flags` at 0x44
const WORK_NO_UNUSED := 0xFF
const WORK_NO_NOT_REGISTERED := 0xFE
const F_COMMON_BIN := 0x10       ## bin and tpl come from the common SMD
const F_COMMON_MOTION := 0x40    ## motion comes from the common SMD
const MM_PER_METER := 0.001      ## the game works in millimetres


# ---------------------------------------------------------------------------------------------
# stage
# ---------------------------------------------------------------------------------------------

## Loads a whole room: the .das plus the block files next to it ("rNNN_00.dat" ...).
## opts: "load_blocks" (default true), "max_blocks" (default 0 = all), "markers" (default true).
static func load_stage(das_path: String, opts: Dictionary = {}) -> Dictionary:
	var res: Dictionary = {"ok": false, "error": "", "path": das_path, "room": "", "blocks": [],
			"blk": {}, "entries": [], "common_smd": {}, "smx": {}, "warnings": []}
	var das: Dictionary = P.open_container(das_path)
	if not das.get("ok", false):
		res["error"] = "stage: %s" % das.get("error", "")
		return res
	res["entries"] = das["entries"]

	var m: RegExMatch = _room_regex().search(_name_of(das_path))
	if m != null:
		res["room"] = m.get_string()      # "r100"

	# the block link file, and the common SMD when the archive carries one
	for it in das["entries"]:
		if it["tag"] == "BLK":
			var blk: Dictionary = parse_blk(it["data"])
			if blk.get("ok", false):
				res["blk"] = blk
			else:
				res["warnings"].append("BLK: %s" % blk.get("error", ""))
		elif it["tag"] == "SMX":
			# game.cpp:379 hands this entry to SmdInit as pSmxh, and smxInit (scroll.cpp:281) copies
			# its per-object parameters onto cModel. Without it every object keeps the model defaults.
			var smx: Dictionary = parse_smx(it["data"])
			if smx.get("ok", false):
				res["smx"] = smx
			else:
				res["warnings"].append("SMX: %s" % smx.get("error", ""))
		elif it["tag"] == "SMD" and res["common_smd"].is_empty():
			var smd: Dictionary = parse_csmd(it["data"])
			if smd.get("ok", false):
				smd["source"] = "das#%d" % it["index"]
				smd["bins"] = _scan_bins(it["data"], smd)
				smd["tpls"] = _scan_tpls(it["data"], smd)
				res["common_smd"] = smd
			else:
				res["warnings"].append("SMD in the archive: %s" % smd.get("error", ""))

	var n_blocks: int = int(res["blk"].get("n_block", 0)) if not res["blk"].is_empty() else 0
	var wanted: int = int(opts.get("max_blocks", 0))
	if wanted > 0 and (n_blocks == 0 or wanted < n_blocks):
		n_blocks = wanted
	if bool(opts.get("load_blocks", true)):
		var dir: String = das_path.get_base_dir()
		var room: String = res["room"]
		for b in range(n_blocks):
			var p := "%s/%s_%02d.dat" % [dir, room, b]
			if not FileAccess.file_exists(p):
				res["warnings"].append("block %d: no %s" % [b, p.get_file()])
				continue
			var block: Dictionary = load_block(p, b)
			if block.get("ok", false):
				res["blocks"].append(block)
			else:
				res["warnings"].append("block %d: %s" % [b, block.get("error", "")])
	res["ok"] = true
	return res


## Scroll extra data `SMX` (include/scroll.h): cSmxData header 0x10, then cSmxWork 0x90 each.
## The record is found by the work's WorkNo, which is what smxInit is called with.
static func parse_smx(d: PackedByteArray) -> Dictionary:
	var out := {"ok": false, "error": "", "version": 0, "n": 0, "works": {}}
	if d.size() < 0x10:
		out.error = "SMX is shorter than its 0x10 header"
		return out
	var version: int = int(d[0])
	var n: int = int(d[1])
	if d.size() < 0x10 + 0x90 * n:
		out.error = "SMX declares %d records, body is %d bytes" % [n, d.size()]
		return out
	var works := {}
	for i in n:
		var p: int = 0x10 + 0x90 * i
		var model_no: int = int(d[p + 0x00])
		works[model_no] = {
			"model_no": model_no,
			"id": int(d[p + 0x01]),
			"ot_type": int(d[p + 0x02]),
			"cull": int(d[p + 0x03]),
			"lit_mask": _be32(d, p + 0x04),
			"flag": _be32(d, p + 0x08),
			"color": _be32(d, p + 0x0C),
			# The tail of cSmxWork that is not the colour: `SpecularColor` (0x84) and the two texture
			# movement speeds `TexU`/`TexV` (0x88/0x8C). The record's Id (0x01) is the mode that says
			# what the payload means — 0 is texture movement, which is the only one whose layout the
			# GC header names, so the other modes are parsed but not animated.
			"spec": _be32(d, p + 0x84),
			"tex_u": _bef32(d, p + 0x88),
			"tex_v": _bef32(d, p + 0x8C),
		}
	out.version = version
	out.n = n
	out.works = works
	out.ok = true
	return out


static func _be32(d: PackedByteArray, p: int) -> int:
	return (int(d[p]) << 24) | (int(d[p + 1]) << 16) | (int(d[p + 2]) << 8) | int(d[p + 3])


## TexU/TexV are big-endian f32; decode_float reads little-endian, so the four bytes are reversed.
static func _bef32(d: PackedByteArray, p: int) -> float:
	return PackedByteArray([d[p + 3], d[p + 2], d[p + 1], d[p]]).decode_float(0)


## One block file: the bare container body with a single `SMD` entry.
static func load_block(path: String, block_no: int = -1) -> Dictionary:
	var res: Dictionary = {"ok": false, "error": "", "path": path, "block": block_no,
			"smd": {}, "bins": [], "tpls": []}
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if raw.is_empty():
		res["error"] = "block: %s is empty or unreadable" % path.get_file()
		return res
	var body: Dictionary = P.parse_container(raw, path.get_file())
	if not body.get("ok", false):
		res["error"] = "block: %s" % body.get("error", "")
		return res
	for it in body["entries"]:
		if it["tag"] == "SMD":
			var smd: Dictionary = parse_csmd(it["data"])
			if not smd.get("ok", false):
				res["error"] = "block: %s" % smd.get("error", "")
				return res
			smd["source"] = path.get_file()
			res["smd"] = smd
			res["bins"] = _scan_bins(it["data"], smd)
			res["tpls"] = _scan_tpls(it["data"], smd)
			res["ok"] = true
			return res
	res["error"] = "block: %s has no SMD entry" % path.get_file()
	return res


# ---------------------------------------------------------------------------------------------
# BLK (include/block.h)
# ---------------------------------------------------------------------------------------------

## The block link file: which blocks exist, the trigger areas and the connect table.
static func parse_blk(d: PackedByteArray) -> Dictionary:
	var res: Dictionary = {"ok": false, "error": "", "n_block": 0, "n_area": 0, "n_connect": 0,
			"links": [], "areas": [], "connects": []}
	if d.size() < 0x18:
		res["error"] = "BLK: %d bytes is less than the 0x18 byte header" % d.size()
		return res
	if P._ascii_z(d, 0, 4) != "BLK":
		res["error"] = "BLK: tag is '%s', not 'BLK'" % P._ascii_z(d, 0, 4)
		return res
	var version: int = P.be_u16(d, 0x04)
	var n_block: int = d[0x07]
	var n_area: int = P.be_u16(d, 0x08)
	var n_connect: int = P.be_u16(d, 0x0A)
	var ofs_link: int = P.be_u32(d, 0x0C)
	var ofs_area: int = P.be_u32(d, 0x10)
	var ofs_connect: int = P.be_u32(d, 0x14)
	if ofs_link + n_block * 0x0C > d.size() or ofs_area + n_area * 0x38 > d.size() \
			or ofs_connect + n_connect * 0x14 > d.size():
		res["error"] = "BLK: tables do not fit: %d blocks @%d, %d areas @%d, %d connects @%d of %d bytes" \
				% [n_block, ofs_link, n_area, ofs_area, n_connect, ofs_connect, d.size()]
		return res

	for i in range(n_block):
		var p: int = ofs_link + i * 0x0C
		var link: Array = []
		for k in range(8):
			var v: int = d[p + 4 + k]
			link.append(-1 if v > 0x7F else v)
		res["links"].append({"flags": d[p], "exists": (d[p] & 1) != 0, "link": link})

	for i in range(n_area):
		res["areas"].append(_area(d, ofs_area + i * 0x38))

	for i in range(n_connect):
		var p: int = ofs_connect + i * 0x14
		var mram: Array = []
		var aram: Array = []
		for k in range(8):
			var a: int = d[p + 4 + k]
			var b2: int = d[p + 0x0C + k]
			mram.append(-1 if a > 0x7F else a)
			aram.append(-1 if b2 > 0x7F else b2)
		res["connects"].append({"flags": d[p], "used": (d[p] & 1) != 0, "block_no": d[p + 1],
				"mram": mram, "aram": aram})

	res["ok"] = true
	res["version"] = version
	res["n_block"] = n_block
	res["n_area"] = n_area
	res["n_connect"] = n_connect
	res["offset_link"] = ofs_link
	res["offset_area"] = ofs_area
	res["offset_connect"] = ofs_connect
	return res


## BlockArea: u32 OT tag, then AREA_HIT_DATA (be_flag, type, the 0x2C byte body), then flags, the
## area number and the ordering-table slot.
static func _area(d: PackedByteArray, p: int) -> Dictionary:
	var be_flag: int = d[p + 0x04]
	var type: int = d[p + 0x05]
	var b: int = p + 0x08           # the body: floor, height, radius, then the type's own fields
	var out: Dictionary = {
		"tag": P.be_u32(d, p), "be_flag": be_flag, "type": type,
		"active": (d[p + 0x34] & 1) != 0,
		"area_no": -1 if d[p + 0x36] > 0x7F else d[p + 0x36], "pri": d[p + 0x37],
		"floor": P.be_f32(d, b), "height": P.be_f32(d, b + 0x04), "radius": P.be_f32(d, b + 0x08),
	}
	match type:
		1:      # AREA_TYPE_XZ4: a vertical prism over a quadrilateral in the XZ plane
			var quad: Array = []
			for k in range(4):
				quad.append(Vector2(P.be_f32(d, b + 0x0C + 8 * k), P.be_f32(d, b + 0x10 + 8 * k)))
			out["quad"] = quad
			out["box"] = _xz4_box(quad, float(out["floor"]), float(out["height"]))
		2:      # AREA_TYPE_CYLINDER
			out["center"] = Vector3(P.be_f32(d, b + 0x0C), float(out["floor"]), P.be_f32(d, b + 0x10))
			out["box"] = AABB(out["center"] - Vector3(out["radius"], 0.0, out["radius"]),
					Vector3(2.0 * out["radius"], out["height"], 2.0 * out["radius"]))
		3:      # AREA_TYPE_EYE: a view cone
			out["center"] = Vector3(P.be_f32(d, b + 0x0C), float(out["floor"]), P.be_f32(d, b + 0x10))
			out["ang"] = Vector2(P.be_f32(d, b + 0x14), P.be_f32(d, b + 0x18))
			out["open_ang"] = P.be_f32(d, b + 0x20)
		_:
			pass
	return out


static func _xz4_box(quad: Array, base_y: float, height: float) -> AABB:
	if quad.is_empty():
		return AABB()
	var lo: Vector2 = quad[0]
	var hi: Vector2 = quad[0]
	for q in quad:
		lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
		hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
	return AABB(Vector3(lo.x, base_y, lo.y), Vector3(hi.x - lo.x, height, hi.y - lo.y))


# ---------------------------------------------------------------------------------------------
# SMD (include/scroll.h cSmd)
# ---------------------------------------------------------------------------------------------

## A block's model set: the cSmd header, the placement records and where each bin / tpl lives.
static func parse_csmd(d: PackedByteArray) -> Dictionary:
	var res: Dictionary = {"ok": false, "error": "", "version": 0, "flag": 0, "n_model": 0,
			"groups": [], "works": [], "n_bin": 0, "n_tpl": 0, "n_motion": 0,
			"bin_table": 0, "tpl_table": 0, "mot_table": 0}
	if d.size() < 0x10:
		res["error"] = "cSmd: %d bytes is less than the 0x10 byte header" % d.size()
		return res
	var version: int = d[0]
	var flag: int = d[1]
	var n_model: int = P.be_u16(d, 0x02)
	var bin_table: int = P.be_u32(d, 0x04)
	var tpl_table: int = P.be_u32(d, 0x08)
	var mot_table: int = P.be_u32(d, 0x0C)
	var base: int = 0x10
	var count: int = n_model
	var groups: Array = []
	if flag & 1:
		# cSmd::getWorkPtr indexes the works behind u32 nGroup and its num[] table (scroll.h grp).
		# Those num[] values are not extra records inside this file. In r100's aggregate SMD they
		# are exactly the work counts of the five .dat blocks (11, 99, 61, 52, 74 = 297) and the
		# records live in the blocks; adding them here walked past the work area into the tables,
		# and records 16..309 held floats like -3.2e34. The area ends at bin_table.
		if d.size() < 0x14:
			res["error"] = "cSmd: the group table starts past the end of the file"
			return res
		var n_group: int = P.be_u32(d, 0x10)
		if 0x14 + n_group * 4 > d.size():
			res["error"] = "cSmd: %d groups do not fit in %d bytes" % [n_group, d.size()]
			return res
		for i in range(n_group):
			groups.append(P.be_u32(d, 0x14 + i * 4))
		base = 0x14 + n_group * 4
	# The bin table opens the section behind the works, so it also bounds them: r100's file puts
	# it at 0x3e0, where exactly 13 records of 0x48 fit behind the 0x28 byte header and no more.
	if bin_table > base and bin_table <= d.size():
		@warning_ignore("integer_division")
		count = mini(count, int((bin_table - base) / WORK_SIZE))
	if base + count * WORK_SIZE > d.size():
		res["error"] = "cSmd: %d records at %d need %d bytes of %d" \
				% [count, base, base + count * WORK_SIZE, d.size()]
		return res

	var works: Array = []
	var used_bin: int = 0
	var used_tpl: int = 0
	var used_motion: int = 0
	for i in range(count):
		var w: Dictionary = _work(d, base + i * WORK_SIZE, i)
		works.append(w)
		if w["work_no"] == WORK_NO_UNUSED:
			continue
		if not (w["flags"] & F_COMMON_BIN):
			if w["bin"] != 0xFF:      # 0xFF: no bin (SmdSetParam substitutes 0 and logs the error)
				used_bin = maxi(used_bin, w["bin"] + 1)
			if w["tpl"] != 0xFF:      # the same for the texture
				used_tpl = maxi(used_tpl, w["tpl"] + 1)
		if w["motion"] != 0xFF and not (w["flags"] & F_COMMON_MOTION):
			used_motion = maxi(used_motion, w["motion"] + 1)

	# The tables carry their own length: the motion reader in scroll.cpp takes the first entry as
	# the count (`num = first / 4`), and the bins and the tpls are laid out the same way, so the file
	# says how many there are and the records only say how many are in use.
	var n_bin: int = _declared_count(d, bin_table, tpl_table if tpl_table > 0 else d.size())
	var n_tpl: int = _declared_count(d, tpl_table, mot_table if mot_table > 0 else d.size())
	var n_motion: int = _declared_count(d, mot_table, d.size())
	if n_bin <= 0:
		n_bin = used_bin
	if n_tpl <= 0:
		n_tpl = used_tpl
	if n_motion <= 0:
		n_motion = used_motion
	# An id past the declared table is not an index at all: the aggregate SMD in r100.das carries
	# records whose bin / tpl bytes hold markers (0xFA, 0xFE), so those are counted, not demanded.
	var warnings: Array = []
	var beyond_bin: int = 0
	var beyond_tpl: int = 0
	for w in works:
		if w["work_no"] == WORK_NO_UNUSED or (w["flags"] & F_COMMON_BIN):
			continue
		if w["bin"] != 0xFF and w["bin"] >= n_bin:
			beyond_bin += 1
		if w["tpl"] != 0xFF and w["tpl"] >= n_tpl:
			beyond_tpl += 1
	if beyond_bin > 0:
		warnings.append("%d records point their bin outside the table (%d entries)" % [beyond_bin, n_bin])
	if beyond_tpl > 0:
		warnings.append("%d records point their tpl outside the table (%d entries)" % [beyond_tpl, n_tpl])

	res["ok"] = true
	res["version"] = version
	res["flag"] = flag
	res["n_model"] = n_model
	res["groups"] = groups
	res["works"] = works
	res["n_bin"] = n_bin
	res["n_tpl"] = n_tpl
	res["n_motion"] = n_motion
	res["n_bin_used"] = used_bin
	res["n_tpl_used"] = used_tpl
	res["n_motion_used"] = used_motion
	res["warnings"] = warnings
	res["refs_beyond_bin"] = beyond_bin
	res["refs_beyond_tpl"] = beyond_tpl
	res["bin_table"] = bin_table
	res["tpl_table"] = tpl_table
	res["mot_table"] = mot_table
	res["used"] = _used(works)
	return res


## cSmdWork: Pos 0x00, Ang 0x0C, Scale 0x18, BinId 0x24, TplId 0x25, MotId 0x26, WorkNo 0x27,
## flags 0x44 (bit4 / bit6: take the bin / motion from the common SMD, low byte -> cObj::attr).
static func _work(d: PackedByteArray, p: int, index: int) -> Dictionary:
	var pos := Vector3(P.be_f32(d, p + 0x00), P.be_f32(d, p + 0x04), P.be_f32(d, p + 0x08))
	var ang := Vector3(P.be_f32(d, p + 0x0C), P.be_f32(d, p + 0x10), P.be_f32(d, p + 0x14))
	var scale := Vector3(P.be_f32(d, p + 0x18), P.be_f32(d, p + 0x1C), P.be_f32(d, p + 0x20))
	var flags: int = P.be_u32(d, p + 0x44)
	return {
		"index": index, "pos": pos, "ang": ang, "scale": scale,
		"bin": d[p + 0x24], "tpl": d[p + 0x25], "motion": d[p + 0x26], "work_no": d[p + 0x27],
		"radius": P.be_f32(d, p + 0x28), "flag": P.be_u32(d, p + 0x2C), "flags": flags,
		"common_bin": (flags & F_COMMON_BIN) != 0, "common_motion": (flags & F_COMMON_MOTION) != 0,
		"attr": flags & 0xFF,
	}


## How many entries a table has: `first / 4`, where the first entry is the offset of the first
## datum from the table itself, so it is also where the table ends (parse_smd_motions reads the
## motion table the same way). `limit` is where the next table (or the file) starts.
static func _declared_count(d: PackedByteArray, table: int, limit: int) -> int:
	if table <= 0 or table + 4 > d.size() or table >= limit:
		return 0
	var first: int = P.be_u32(d, table)
	if first <= 0 or first % 4 != 0:
		return 0
	@warning_ignore("integer_division")
	var n: int = first / 4
	if n > 0x400 or table + n * 4 > mini(limit, d.size()):
		return 0
	return n


## cSmd::getBinPtr: `tbl + ((u32*) tbl)[id]`, the table at cSmd + BinTblOfs.
static func bin_offset(d: PackedByteArray, smd: Dictionary, id: int) -> int:
	return _table_offset(d, int(smd.get("bin_table", 0)), int(smd.get("n_bin", 0)), id)


static func tpl_offset(d: PackedByteArray, smd: Dictionary, id: int) -> int:
	return _table_offset(d, int(smd.get("tpl_table", 0)), int(smd.get("n_tpl", 0)), id)


static func motion_offset(d: PackedByteArray, smd: Dictionary, id: int) -> int:
	return _table_offset(d, int(smd.get("mot_table", 0)), int(smd.get("n_motion", 0)), id)


static func _table_offset(d: PackedByteArray, table: int, count: int, id: int) -> int:
	if table <= 0 or id < 0 or id >= count:
		return -1
	var ofs: int = table + P.be_u32(d, table + id * 4)
	if ofs < 0 or ofs >= d.size():
		return -1
	return ofs


## Every distinct bin a block needs, with the size it spans to the next one (the bin table is in
## ascending offset order, so a bin ends where the next starts; the last one runs to the tpl table).
static func _scan_bins(d: PackedByteArray, smd: Dictionary) -> Array:
	var out: Array = []
	var n: int = int(smd["n_bin"])
	if n <= 0:
		return out
	var table: int = int(smd["bin_table"])
	var pairs: Array = []
	for i in range(n):
		if table + i * 4 + 4 > d.size():
			break
		pairs.append({"id": i, "offset": table + P.be_u32(d, table + i * 4)})
	var table_end: int = table + n * 4
	pairs = pairs.filter(func(p): return int(p["offset"]) >= table_end and int(p["offset"]) < d.size())
	pairs.sort_custom(func(a, b): return int(a["offset"]) < int(b["offset"]))
	var stop_all: int = int(smd["tpl_table"]) if int(smd["tpl_table"]) > 0 else d.size()
	for k in range(pairs.size()):
		var start: int = int(pairs[k]["offset"])
		var stop: int = int(pairs[k + 1]["offset"]) if k + 1 < pairs.size() else stop_all
		if start < 0 or stop > d.size() or stop <= start:
			continue
		var head: Dictionary = P.parse_bin_model(d.slice(start, stop))
		out.append({"id": int(pairs[k]["id"]), "offset": start, "size": stop - start,
				"ok": head.get("ok", false), "parts": int(head.get("n_parts", 0)),
				"version": int(head.get("version", 0)), "error": head.get("error", "")})
	return out


static func _scan_tpls(d: PackedByteArray, smd: Dictionary) -> Array:
	var out: Array = []
	var n: int = int(smd["n_tpl"])
	var table: int = int(smd["tpl_table"])
	for i in range(n):
		var ofs: int = _table_offset(d, table, n, i)
		if ofs < 0:
			out.append({"id": i, "offset": -1, "ok": false})
			continue
		out.append({"id": i, "offset": ofs, "ok": _looks_like_tpl(d, ofs)})
	return out


static func _looks_like_tpl(d: PackedByteArray, ofs: int) -> bool:
	if ofs + 0x0C > d.size():
		return false
	return P.be_u32(d, ofs) in [0x0020AF30, 0x0020AF31, 0x0020AF32]


# ---------------------------------------------------------------------------------------------
# scene
# ---------------------------------------------------------------------------------------------

## Turns a loaded stage into a scene: one node per block, one marker per placement record.
## The geometry itself (ModelData mesh data, step 3) is not built yet, so the markers carry the
## record's transform and its numbers in the metadata -- they are what proves the placement math.
static func build_scene(stage: Dictionary, opts: Dictionary = {}) -> Node3D:
	var root := Node3D.new()
	root.name = "Stage_%s" % (stage.get("room", "?") if stage.get("room", "") != "" else "room")
	root.set_meta("source", stage.get("path", ""))
	var unit: float = float(opts.get("unit", MM_PER_METER))
	var size: float = float(opts.get("marker_size", 0.5))
	var common: Dictionary = stage.get("common_smd", {})
	for block in stage.get("blocks", []):
		var smd: Dictionary = block["smd"]
		var node := Node3D.new()
		node.name = "Block%02d" % int(block["block"])
		node.set_meta("file", str(block["path"]).get_file())
		node.set_meta("n_model", smd["n_model"])
		node.set_meta("n_bin", smd["n_bin"])
		node.set_meta("n_tpl", smd["n_tpl"])
		node.set_meta("n_motion", smd["n_motion"])
		root.add_child(node)
		for w in smd["works"]:
			if w["work_no"] == WORK_NO_UNUSED:
				continue
			var marker := MeshInstance3D.new()
			marker.name = "w%03d_%s" % [int(w["index"]), str(w["work_no"])]
			var mesh := BoxMesh.new()
			mesh.size = Vector3.ONE * size
			marker.mesh = mesh
			marker.transform = record_transform(w, unit, true)
			marker.set_meta("work_no", w["work_no"])
			marker.set_meta("bin", w["bin"])
			marker.set_meta("tpl", w["tpl"])
			marker.set_meta("motion", w["motion"])
			marker.set_meta("flags", w["flags"])
			marker.set_meta("from_common", w["common_bin"] or w["common_motion"])
			if w["common_bin"] and not common.is_empty():
				var hit: Dictionary = find_bin(common.get("bins", []), int(w["bin"]))
				marker.set_meta("common_bin_ok", bool(hit.get("ok", false)))
				marker.set_meta("common_bin_size", int(hit.get("size", 0)))
			node.add_child(marker)
	return root


## cSmdWork -> the node's transform: millimetres to metres, the record's angles in radians as
## Euler XYZ, its scale straight through. The order the game composes the angles in lives in
## cObj::setRot (step 3), so this is the placement convention, not yet a claim about the model.
static func record_transform(w: Dictionary, unit: float = MM_PER_METER, apply_scale: bool = true) -> Transform3D:
	# cCoord::matCalc (include/model.h:47) builds trans * rot * scale: a vertex is scaled, then
	# turned, then put at the record's position - so the node basis is rot * scale and the origin
	# is that position untouched. Composing it as scale * rot (the old code) is only equal for a
	# uniform scale, and rotating the origin as well (also tried) blows the room up: measured
	# 256 x 193 x 256 m against 276 x 52 x 83 m with it left alone.
	# The game's RotMatrix is Rz * Ry * Rx (src/game/math_sub.cpp:2 and the comment above
	# RotMatrix), i.e. a vector turns about X first, then Y, then Z. Godot's order of the same
	# product is EULER_ORDER_ZYX; EULER_ORDER_YXZ was a guess and is off by 38.5 deg on average
	# (worst 240 deg) on the 297 records of r100.
	var r := Basis.from_euler(w["ang"] as Vector3, EULER_ORDER_ZYX)
	var sc: Vector3 = (w["scale"] as Vector3) if apply_scale else Vector3.ONE
	return Transform3D(r * Basis.from_scale(sc), (w["pos"] as Vector3) * unit)


## Counts for a log line: what the stage holds, per block.
static func describe(stage: Dictionary) -> Array:
	var out: Array = []
	for block in stage.get("blocks", []):
		var smd: Dictionary = block["smd"]
		var bins: Array = block["bins"]
		var good: int = 0
		for b in bins:
			if b["ok"]:
				good += 1
		out.append("block %02d (%s): nModel %d, records %d, bin %d (%d parsed as ModelData), tpl %d, motion %d, groups %d" \
				% [int(block["block"]), str(block["path"]).get_file(), smd["n_model"],
				smd["works"].size(), smd["n_bin"], good, smd["n_tpl"], smd["n_motion"],
				smd["groups"].size()])
	return out


## The scanned bin with this id (see _scan_bins), or an empty dictionary.
static func find_bin(bins: Array, id: int) -> Dictionary:
	for b in bins:
		if int(b["id"]) == id:
			return b
	return {}


static func _used(works: Array) -> Dictionary:
	var sw: int = 0
	var reg: int = 0
	var common: int = 0
	for w in works:
		if w["work_no"] == WORK_NO_UNUSED:
			continue
		sw += 1
		if w["work_no"] != WORK_NO_NOT_REGISTERED:
			reg += 1
		if w["common_bin"] or w["common_motion"]:
			common += 1
	return {"placed": sw, "registered": reg, "from_common": common,
			"unused": works.size() - sw}


static func _name_of(path: String) -> String:
	return path.get_file()


static func _room_regex() -> RegEx:
	var re := RegEx.new()
	re.compile("r[0-9A-Fa-f]{3}")
	return re
