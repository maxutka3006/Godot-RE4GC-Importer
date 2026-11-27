@tool
class_name Re4Stage
extends RefCounted
## Stage builder, step 5: turns a loaded room into Godot nodes with real geometry and textures.
##
## StageLoader (step 2) reads where everything is; this file decodes the bins and palettes it points
## at and puts a MeshInstance3D where the game puts the object. Records whose bin lives in the
## room's common SMD (flag 0x10) take it from the .das, the rest from their own block file.

const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const TP = preload("res://re4/TplTexture.gd")

const F_COMMON_BIN := 0x10

## rg100.cpp r100Init builds eight models straight from the room archive with SetObjSmd, outside the
## SMD/BLK tables, so no work record ever points at them. ARC n is das entry n-4 (scroll_scene.cpp
## arc(): source-4). Positions are the script's millimetres turned to metres, the rotation its
## Rz*Ry*Rx radians. "hide" lists cModel::pList entries the script sets to scale 0, "ot" an
## ordering-table override. The cop models live in the else branch of `RsfCheck(G_ROOM_ID, 10)`.
const SCRIPT_MODELS := [
	{"name": "car", "bin": 0x1D, "tpl": 0x1E, "pos": Vector3(-102.497, -0.687, 1.953),
			"ry": 0.812328577, "hide": [11, 13, 15]},
	{"name": "carSub", "bin": 0x1F, "tpl": 0x20, "pos": Vector3(-60.821, -0.055, -17.23),
			"ry": -1.50098312},
	{"name": "cop0", "bin": 0x24, "tpl": 0x25, "pos": Vector3(-102.497, -0.687, 1.953),
			"ry": 0.812328577, "ot": 4, "when": "not10"},
	{"name": "cop0_add", "bin": 0x27, "tpl": 0x28, "pos": Vector3(-102.497, -0.687, 1.953),
			"ry": 0.812328577, "ot": 4, "when": "not10"},
	{"name": "cop1", "bin": 0x26, "tpl": 0x25, "pos": Vector3(-102.497, -0.687, 1.953),
			"ry": 0.812328577, "ot": 4, "when": "not10"},
	{"name": "cop1_add", "bin": 0x29, "tpl": 0x2A, "pos": Vector3(-102.497, -0.687, 1.953),
			"ry": 0.812328577, "ot": 4, "when": "not10"},
	# rg100.cpp:146: only when pSys->eff_country != 0, and its TPL-pair sibling (0x33) takes its
	# palette from the em module sub-archive, which is not part of this .das
	{"name": "smd_object", "bin": 0x31, "tpl": 0x32, "pos": Vector3(45.442, -0.43, -8.8),
			"ry": 0.0, "when": "country"},
]


## Builds the room: {ok, error, root, stats}
## opts: "build_meshes" (default true), "max_blocks" (0 = all), "textures" (default true)
## Adds one placed model's primitive census to the stats: the game's DBG_ROOM_WIRE_DISP "Poly" is
## the primitive count (quad = 1, strip of n vertices = n-2), while stats.triangles is what the mesh
## expands to. Keeping both lets the two be compared in the same unit.
static func _add_census(stats: Dictionary, m: Dictionary) -> void:
	if not m.has("census"):
		m["census"] = MB.census(m)
	var c: Dictionary = m["census"]
	stats.n_poly = int(stats.n_poly) + int(c.n_poly)
	stats.quads = int(stats.quads) + int(c.quads)
	stats.plain_tris = int(stats.plain_tris) + int(c.tris)
	stats.strips = int(stats.strips) + int(c.strips)
	stats.strip_verts = int(stats.strip_verts) + int(c.strip_verts)


static func build(stage: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var res := {"ok": false, "error": "", "root": null,
			"stats": {"records": 0, "placed": 0, "no_bin": 0, "meshes": 0, "tpls": 0,
					"triangles": 0, "room_texs": 0, "tex_max": -1, "untextured": 0,
					"n_poly": 0, "quads": 0, "plain_tris": 0, "strips": 0, "strip_verts": 0,
					"empty_tex": 0, "script_models": 0, "script_tris": 0, "errors": []}}
	var root := Node3D.new()
	root.name = "Room_%s" % stage.get("room", "?")
	res.root = root
	var stats: Dictionary = res.stats

	# the room's own bins live in the SMD entry of the .das (flag 0x10 points there)
	var common := _common_bins(stage)
	if not common.ok:
		stats.errors.append(common.error)

	var room_pal: Array = _room_textures(stage, stats)
	# The debug rooms ship a constant filler in the palette slots of the art they omit, which
	# decodes to a flat black texture: in r100 those are the four slots the forest trees use, so
	# the whole wood reads as black spikes. Flat black is reported (stats.empty_tex) and drawn as
	# a neutral swatch so the geometry stays readable; "empty_grey": false keeps the raw bytes.
	if bool(opts.get("empty_grey", true)):
		room_pal = _substitute_empty(room_pal, stats, bool(opts.get("empty_alpha", false)))
	var stub_ids: Array = stats.get("stub_ids", [])
	var mesh_cache := {}
	var tex_cache := {}
	# the room is streamed as several .dat blocks; they cover overlapping space, so a
	# caller may want one block alone instead of the whole room (block = -1 keeps all)
	var only_block: int = int(opts.get("block", -1))
	# the BLK streaming table binds each trigger area to a block plus the blocks its link record
	# names; the game keeps only those in memory, which is why r100 shows three blocks, not five
	var only_set: Array = []
	var want_area: int = int(opts.get("block_area", -1))
	# A call may name a world point instead of an area number. The volume that contains it is the
	# one the game itself would pick (checkBlockArea), so the block set comes from the data
	# rather than from a number typed into the render script.
	if opts.has("block_area_pos"):
		var blk_at := blk_areas(stage)
		if blk_at.get("ok", false):
			# The BLK keeps the trigger volumes in thousandths of a metre, the same unit as the work
			# scale of 0.001, so the metres of a camera point have to be scaled before the test.
			var start_pt: Vector3 = (opts["block_area_pos"] as Vector3) * 1000.0
			want_area = int(blk_area_at(blk_at.get("boxes", []), start_pt).get("area", -1))
	if want_area >= 0:
		var blk := blk_areas(stage)
		if blk.get("ok", false):
			only_set = (blk["map"] as Dictionary).get(want_area, [])
			if only_set.is_empty():
				stats.errors.append("block area %d: BLK has %d" % [want_area, int(blk["areas"])])
		else:
			stats.errors.append("block area: no BLK table in the room")
	for block in stage.get("blocks", []):
		if only_block >= 0 and int(block.get("block", -1)) != only_block:
			continue
		if not only_set.is_empty() and not only_set.has(int(block.get("block", -1))):
			continue
		var path: String = str(block["path"])
		var data: PackedByteArray = FileAccess.get_file_as_bytes(path)
		if data.is_empty():
			stats.errors.append("%s: unreadable" % path.get_file())
			continue
		# the scan offsets are relative to the SMD entry, not to the file: a .dat file is a
		# container whose body starts after the header
		var body: Dictionary = P.parse_container(data, path.get_file())
		var bdata: PackedByteArray = data
		if body.get("ok", false):
			for it in body["entries"]:
				if it["tag"] == "SMD":
					bdata = it["data"]
					break
		var bins := {}
		for b in block.get("bins", []):
			if b.get("ok", false):
				bins[int(b["id"])] = b
		var tpl_offsets: Array = []
		for t in block.get("tpls", []):
			if t.get("ok", false) and int(t["offset"]) >= 0:
				tpl_offsets.append(int(t["offset"]))
		tpl_offsets.sort()
		var blk_no: int = int(block["block"])
		var smx_by_no: Dictionary = (stage.get("smx", {}) as Dictionary).get("works", {})
		var node := Node3D.new()
		node.name = "Block%02d" % int(block["block"])
		root.add_child(node)
		for w in block["smd"]["works"]:
			stats.records += 1
			if int(w["work_no"]) == SL.WORK_NO_UNUSED:
				continue
			var from_common: bool = bool(w.get("common_bin", false))
			var bin_id: int = int(w["bin"])
			var holder: Dictionary = common if from_common else {"data": bdata, "bins": bins, "tag": "blk"}
			var hit: Dictionary = (holder.get("bins", {}) as Dictionary).get(bin_id, {})
			if hit.is_empty():
				stats.no_bin += 1
				continue
			# scroll.cpp smxInit(obj, w->WorkNo): the object's parameters come from the SMX record with
			# the same WorkNo. A work the room never registered (0xFE) has no record and keeps the model
			# defaults. CullMode 0 -> GX_CULL_BACK, 2 -> none (trans.cpp:1158); MaterialColor -> albedo.
			var sw: Dictionary = smx_by_no.get(int(w["work_no"]), {})
			var s_cull: int = int(sw.get("cull", -1))
			var s_col: int = int(sw.get("color", -1))
			if not sw.is_empty():
				stats["smx"] = int(stats.get("smx", 0)) + 1
			# the block number belongs in the key: block 0 bin 7 and block 1 bin 7 are different meshes,
			# and without it the cache handed one block's geometry to another (281 works shared 57 meshes)
			var key := "%s%d:%d:%d:%d:%d" % [holder.get("tag", "blk"), blk_no, bin_id, int(w["tpl"]),
					s_cull, s_col]
			var mi := MeshInstance3D.new()
			mi.name = "w%03d" % int(w["index"])
			# the debug rooms carry Scale 10 on a few records; applied as the game does (matCalc
			# multiplies by it) the room measures 395 x 133 x 339 m against the 276 x 52 x 83 m
			# that the AREA_HIT_DATA boxes of the same .das allow, so it is off unless asked for
			mi.transform = SL.record_transform(w, SL.MM_PER_METER, bool(opts.get("record_scale", false)))
			if opts.get("build_meshes", true):
				if not mesh_cache.has(key):
					var off: int = int(hit["offset"])
					var size: int = int(hit["size"])
					var raw: PackedByteArray = (holder.data as PackedByteArray).slice(off, off + size)
					var m: Dictionary = MB.parse(raw)
					if not m.ok:
						stats.errors.append("%s bin %d: %s" % [path.get_file(), bin_id, m.error])
						continue
					var texs: Array = []
					if opts.get("textures", true):
						var tpl_id: int = int(w["tpl"])
						# scroll.cpp: a record flagged 0x10 takes bin *and* tpl from the common SMD,
						# every other record takes the tpl of its own block. The block tables of the
						# debug rooms are empty stubs, and that is data rather than a parse error, so
						# there is no fallback: an empty palette draws the part untextured instead of
						# borrowing a texture that belongs to another record.
						var tkey := "%s:%d:%d" % [path.get_file(), 1 if from_common else 0, tpl_id]
						if not tex_cache.has(tkey):
							# trans.cpp:1172-1186: a texture id walks the model's own palette first and
							# the additional one (cModelInfo::addTplAddr, which scroll.cpp always feeds
							# the common SMD) after it; a palette with numDescriptors == 0 sends every
							# id straight to the additional one. The .dat block tables here hold that
							# zero stub, so the room's surfaces are textured by the common palette -
							# the same concatenation the game builds.
							var pal: Array = []
							if not from_common:
								var tpl_data := _tpl_bytes(bdata, tpl_offsets, tpl_id)
								if not tpl_data.is_empty():
									pal = TP.palette_textures(tpl_data)
							pal = pal + room_pal
							tex_cache[tkey] = pal
							stats.tpls += 1
						texs = tex_cache[tkey]
					for pp in m.get("parts", []):
						stats.tex_max = maxi(int(stats.tex_max), int(pp.get("tex_id", -1)))
						if texs.is_empty() or int(pp.get("tex_id", -1)) >= texs.size():
							stats.untextured += 1
					var tint := Color(1, 1, 1, 1)
					if s_col >= 0:
						tint = Color(((s_col >> 24) & 0xFF) / 255.0, ((s_col >> 16) & 0xFF) / 255.0,
								((s_col >> 8) & 0xFF) / 255.0, 1.0)
					# `stub_ids` counts the filler slots of the ROOM palette, but `texs` is the work's
					# own palette with the room palette appended after it (trans.cpp:1172-1186). A part
					# that points at a filler therefore carries the shifted index, and unshifted ids
					# pointed at the work's own textures instead: the filler surfaces fell through to
					# the flat-black branch and were drawn as unshaded ground shadows.
					var stubs: Array = stub_ids
					var shift: int = texs.size() - room_pal.size()
					if shift != 0:
						stubs = []
						for k in stub_ids:
							stubs.append(int(k) + shift)
					if bool(opts.get("pal_debug", false)):
						var _pl: Array = []
						for _pp in (m.get("parts", []) as Array).slice(0, 6):
							var _t: int = int(_pp.get("tex_id", -1))
							var _tx: Texture2D = texs[_t] if _t >= 0 and _t < texs.size() else null
							_pl.append("%d%s%s" % [_t, "*" if _t in stubs else "", "B" if MB.flat_black(_tx) else ""])
						print("D key=%s common=%s texs=%d room=%d stubs=%s parts=%s" % [str(key), str(from_common),
								texs.size(), room_pal.size(), str(stubs).replace(" ", ""), ",".join(_pl)])
					mesh_cache[key] = {"mesh": MB.to_array_mesh(m, {"textures": texs, "stub_ids": stubs,
							"cull": s_cull, "albedo": tint}), "tris": MB.triangle_count(m), "census": MB.census(m)}
					stats.meshes += 1
				mi.mesh = mesh_cache[key].mesh
				stats.triangles += int(mesh_cache[key].tris)
				_add_census(stats, mesh_cache[key])
				stats.placed += 1
				_smx_apply(mi, int(sw.get("ot_type", 0)), (int(sw.get("flag", 0)) & 8) != 0,
						int(sw.get("lit_mask", -1)))
				_smx_scroll(mi, sw)
			node.add_child(mi)

	# rooms other than r100 keep every model inside the archive: each SMD entry is a block.
	# r100 is the exception the old branch skipped: its .das carries two SMD tables of its own
	# (13 and 18 works) beside the five .dat blocks, and 29 of those 31 objects stand at least
	# 20 m from anything a block places, so they are neither repeats nor stray records.
	if (stage.get("blocks", []) as Array).is_empty() or bool(opts.get("room_works", true)):
		for sm in _das_smds(stage):
			var snode := Node3D.new()
			snode.name = "BlockDAS%02d" % int(sm["index"])
			root.add_child(snode)
			var smx_by_no: Dictionary = (stage.get("smx", {}) as Dictionary).get("works", {})
			for w in sm["smd"]["works"]:
				stats.records += 1
				if int(w["work_no"]) == SL.WORK_NO_UNUSED:
					continue
				var hit2: Dictionary = (sm["bins"] as Dictionary).get(int(w["bin"]), {})
				if hit2.is_empty():
					stats.no_bin += 1
					continue
				var mi2 := MeshInstance3D.new()
				mi2.name = "w%03d" % int(w["index"])
				mi2.transform = SL.record_transform(w, SL.MM_PER_METER, bool(opts.get("record_scale", false)))
				if opts.get("build_meshes", true):
					# scroll.cpp smxInit: this branch (a room with no .dat blocks, which is every room
					# but r100) used to skip the SMX record completely, so cull mode, material colour,
					# ot_type, the light mask and the alpha flag of the room never reached the scene.
					var sw2: Dictionary = smx_by_no.get(int(w["work_no"]), {})
					var cull2: int = int(sw2.get("cull", -1))
					var col2: int = int(sw2.get("color", -1))
					var ot2: int = int(sw2.get("ot_type", 0))
					var ao2: bool = (int(sw2.get("flag", 0)) & 8) != 0
					if not sw2.is_empty():
						stats["smx"] = int(stats.get("smx", 0)) + 1
					var key2 := "das%d:%d:%d:%d:%d:%d" % [int(sm["index"]), int(w["bin"]),
							cull2, col2, ot2, 1 if ao2 else 0]
					if not mesh_cache.has(key2):
						var off2: int = int(hit2["offset"])
						var size2: int = int(hit2["size"])
						var raw2: PackedByteArray = (sm["data"] as PackedByteArray).slice(off2, off2 + size2)
						var m2: Dictionary = MB.parse(raw2)
						if not m2.ok:
							stats.errors.append("bin %d: %s" % [int(w["bin"]), m2.error])
							continue
						var pal2: Array = sm["palette"]
						if pal2.is_empty():
							pal2 = room_pal
						var texs2: Array = pal2 if opts.get("textures", true) else []
						for pp in m2.get("parts", []):
							stats.tex_max = maxi(int(stats.tex_max), int(pp.get("tex_id", -1)))
						var tint2 := Color(1, 1, 1, 1)
						if col2 >= 0:
							tint2 = Color(((col2 >> 24) & 0xFF) / 255.0, ((col2 >> 16) & 0xFF) / 255.0,
									((col2 >> 8) & 0xFF) / 255.0, 1.0)
						mesh_cache[key2] = {"mesh": MB.to_array_mesh(m2, {"textures": texs2,
								"stub_ids": stub_ids, "cull": cull2, "albedo": tint2}),
								"tris": MB.triangle_count(m2), "census": MB.census(m2)}
						stats.meshes += 1
					mi2.mesh = mesh_cache[key2].mesh
					stats.triangles += int(mesh_cache[key2].tris)
					_add_census(stats, mesh_cache[key2])
					stats.placed += 1
					_smx_apply(mi2, ot2, ao2, int(sw2.get("lit_mask", -1)))
					_smx_scroll(mi2, sw2)
				snode.add_child(mi2)
	# the scripted models of the room: SetObjSmd pairs that no work record mentions. They come from
	# rg100.cpp r100Init, not from the SMD/BLK tables, so a scene that only wants the static level
	# can leave them out.
	if bool(opts.get("script_models", true)):
		_script_models(stage, root, stats, opts)
	if bool(opts.get("etc_models", true)):
		_etc_models(stage, root, stats, opts)
	if bool(opts.get("lights", false)):
		_room_lights(stage, root, stats, opts)
	if bool(opts.get("fog", false)):
		_room_fog(stage, root, stats)
	if bool(opts.get("etc", false)):
		_etc_models(stage, root, stats, opts)
	# the room collision of atari.h, laid over the geometry for comparison
	if bool(opts.get("collision", false)):
		_sat_collision(stage, root, stats)
	# an outdoor room keeps its ground art in a .dat block; r101 has none, so the walkable surface
	# of the collision is the only floor the archive describes and can be built as real geometry
	# the collision can be wanted without the drawn plate: a scene may put its own ground art on top
	if bool(opts.get("sat_ground", false)) or bool(opts.get("sat_collision", false)):
		_sat_ground(stage, root, stats, opts)
	# r100 stacks block pieces on top of themselves: the same mesh (same RID) placed again so that
	# its XZ footprint covers most of the one already standing there. Identity (same spot, same yaw)
	# finds nothing at all, overlap is the measure that matches what is seen, so the pass is opt-in
	# with a threshold rather than a default cull - a 60% overlap can also be a legal joint.
	stats.deduped = 0
	if float(opts.get("dedupe_overlap", 0.0)) > 0.0:
		stats.deduped = _dedupe_overlap(root, float(opts["dedupe_overlap"]))
	# The same art placed again within a few metres is a stacked copy, not a second bridge: r100
	# repeats the 35.8 x 4.4 x 17 deck right on top of itself (Block03 w025 and w039 stand 1.9 m
	# apart at the very same yaw -58.8). Kept as a distance test because two real spans never sit
	# that close, while an overlap test misses them once the ground tilts.
	stats.deduped_near = 0
	var near_m := float(opts.get("dedupe_near", 3.0))
	if near_m > 0.0:
		stats.deduped_near = _dedupe_near(root, near_m)
	# r100 carries two mutually exclusive bridge work sets: r100Init plus the room flag pick 37/38 or
	# 23/44, and the .das holds both at once. Drawing both is the pile that reads as extra bridges.
	# -1 keeps every work (what the archive literally says), 0 starts on 37/38, 1 on 23/44. The room
	# starts on 37/38 (r100Init leaves the room flag clear), so 0 is the state the player first sees
	# and the default: drawing both sets is what piles the extra bridges on top of each other.
	stats.hidden_works = 0
	var hide_ids: Array = []
	# The two work numbers belong to r100's bridge sets and to nothing else: every other room in
	# the game keeps ordinary scenery at 23 and 44. Measured on r120, the default was dropping
	# work 23 (bin 23, -73.9, 0, -8.8) and work 44 (bin 31, -29.7, 1.0, -5.3) -- two pieces of the
	# room's own art, gone with no option having asked for it. So the pick only applies to the room
	# whose .das carries both sets, and every other room keeps all its works.
	var variant := int(opts.get("bridge_variant", 0))
	if str(stage.get("room", "")) == "r100":
		if variant == 0:
			hide_ids = [23, 44]
		elif variant == 1:
			hide_ids = [37, 38]
	for it in String(str(opts.get("hidden_works", ""))).split(",", false):
		hide_ids.append(int(String(it).strip_edges()))
	if not hide_ids.is_empty():
		stats.hidden_works = _hide_works(root, hide_ids)
	res.ok = true
	return res


## Drops a mesh instance when the same mesh already covers more than `threshold` of its XZ
## footprint; returns how many nodes were removed.
static func _dedupe_overlap(root: Node3D, threshold: float) -> int:
	var by_sig: Dictionary = {}
	var order: Array = []
	_collect_footprints(root, Transform3D.IDENTITY, by_sig, order, {})
	var drop: Array = []
	for rid in order:
		var arr: Array = by_sig[rid]
		if arr.size() < 2:
			continue
		var keep: Array = []
		for it in arr:
			var dup := false
			for k in keep:
				if _rect_overlap(it["r"], k["r"]) > threshold:
					dup = true
					break
			if dup:
				drop.append(it["n"])
			else:
				keep.append(it)
	for n in drop:
		var p: Node = (n as Node).get_parent()
		if p != null:
			p.remove_child(n)
		(n as Node).queue_free()
	return drop.size()


## Hides every mesh instance placed from a work whose index is in `ids`. The nodes carry "w%03d",
## so the work number is read back from the name; hiding instead of removing keeps the records and
## the triangle statistics intact, which is what the port comparison needs.
static func _hide_works(root: Node3D, ids: Array) -> int:
	var want: Dictionary = {}
	for i in ids:
		if int(i) >= 0:
			want[int(i)] = true
	if want.is_empty():
		return 0
	var n := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var nm := String((mi as Node).name)
		if nm.length() != 4 or not nm.begins_with("w"):
			continue
		if want.has(int(nm.substr(1))):
			(mi as Node).visible = false
			n += 1
	return n


## Footprint of every mesh instance below `n` in world XZ, keyed by a geometric signature: the same
## art is stored once per bin in these rooms, so one bridge appears as four separate meshes with the
## same verts, tris and box, and a RID key would never compare them with each other.
static func _collect_footprints(n: Node, xf: Transform3D, by_sig: Dictionary, order: Array,
		sig_cache: Dictionary) -> void:
	for c in n.get_children():
		var cx: Transform3D = xf
		if c is Node3D:
			cx = xf * (c as Node3D).transform
		var mi := c as MeshInstance3D
		if mi != null and mi.mesh != null:
			var a: AABB = mi.mesh.get_aabb()
			var ctr: Vector3 = cx * a.get_center()
			var s: Vector3 = cx.basis.get_scale()
			var ex: Vector3 = Vector3(a.size.x * absf(s.x), 0.0, a.size.z * absf(s.z)) * 0.5
			var rid = mi.mesh.get_rid()
			var sig: String = str(sig_cache.get(rid, ""))
			if sig.is_empty():
				sig = _mesh_signature(mi.mesh)
				sig_cache[rid] = sig
			if not by_sig.has(sig):
				by_sig[sig] = []
				order.append(sig)
			(by_sig[sig] as Array).append({"r": Rect2(ctr.x - ex.x, ctr.z - ex.z, ex.x * 2.0, ex.z * 2.0), "n": c})
		_collect_footprints(c, cx, by_sig, order, sig_cache)


## Shape fingerprint of a mesh that survives being loaded into a different bin: vertex and triangle
## counts, the box, and a hash of the vertex cloud around the box centre (local space, so a rotated
## copy still matches). Cheap enough to run once per RID.
static func _mesh_signature(m: Mesh) -> String:
	var a: AABB = m.get_aabb()
	var h: int = 17
	var tris: int = 0
	var verts: int = 0
	var c: Vector3 = a.get_center()
	for s in range(m.get_surface_count()):
		var arr: Array = m.surface_get_arrays(s)
		if arr.is_empty():
			continue
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		verts += v.size()
		@warning_ignore("integer_division")
		tris += (idx.size() if idx.size() > 0 else v.size()) / 3
		@warning_ignore("integer_division")
		var step: int = maxi(1, v.size() / 24)
		var i: int = 0
		while i < v.size():
			var d: Vector3 = v[i] - c
			h = (h * 31 + int(round(d.x * 8.0)) * 7 + int(round(d.y * 8.0)) * 13
					+ int(round(d.z * 8.0)) * 17) & 0x7FFFFFFF
			i += step
	return "%d/%d/%.2f/%.2f/%.2f/#%d" % [verts, tris, a.size.x, a.size.y, a.size.z, h]


## Hides a copy of the same art that stands within `metres` of one already placed, measured between
## footprint centres in world XZ. The first instance of every signature stays, the stacked ones are
## only made invisible so the records, the work numbers and the triangle statistics stay untouched.
static func _dedupe_near(root: Node3D, metres: float) -> int:
	var by_sig: Dictionary = {}
	var order: Array = []
	_collect_footprints(root, Transform3D.IDENTITY, by_sig, order, {})
	var n := 0
	for sig in order:
		var list: Array = by_sig[sig]
		if list.size() < 2:
			continue
		var kept: Array = []
		for e in list:
			var r: Rect2 = e["r"]
			var c := Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5)
			var dup := false
			for k in kept:
				if c.distance_to(k) <= metres:
					dup = true
					break
			if dup:
				(e["n"] as Node).visible = false
				n += 1
			else:
				kept.append(c)
	return n


static func _rect_overlap(a: Rect2, b: Rect2) -> float:
	var i: Rect2 = a.intersection(b)
	if i.size.x <= 0.0 or i.size.y <= 0.0:
		return 0.0
	var small: float = minf(a.size.x * a.size.y, b.size.x * b.size.y)
	if small <= 0.001:
		return 0.0
	return (i.size.x * i.size.y) / small


## The SMX parameters that live outside the mesh (scroll.cpp SmxSetFlag / smxInit). ot_type is the
## GX ordering-table slot the game draws the object in, mapped to render_priority; LitSelectMask is
## the set of room lights that reach the object, mapped to Godot layer bits (bit k = light k of the
## LIT table); flag bit3 raises alpha_omit to 0x80, which a scissor reproduces. Bits 0, 2, 4 and 5
## only change be_flag and cObjScr attributes and have no separate effect on how a surface looks, so
## they are parsed but not applied.
static func _smx_apply(mi: MeshInstance3D, ot: int, alpha_omit: bool, lit_mask: int) -> void:
	if lit_mask >= 0:
		mi.layers = maxi(lit_mask & 0xFFFFF, 1)
	else:
		# A work the room never registered keeps cObj's default LightInfo, which selects every light;
		# leaving the Godot default of layer 1 would make it lit by light 0 only.
		mi.layers = 0xFFFFF
	if mi.mesh == null:
		return
	# A surface is blended when the SMX tint itself carries alpha below one: the game runs those
	# through the TEV alpha output, and a Godot material left on TRANSPARENCY_DISABLED drops that
	# alpha and draws the pane solid, which is what turned every window of the car into a slab.
	# Depth stays tested but unwritten, or the glass would occlude the cabin behind it.
	var blend := false
	for si in mi.mesh.get_surface_count():
		var s0: Material = mi.mesh.surface_get_material(si)
		if s0 is BaseMaterial3D:
			var b0: BaseMaterial3D = s0 as BaseMaterial3D
			if b0.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and b0.albedo_color.a < 0.99:
				blend = true
	if ot == 0 and not alpha_omit and not blend:
		return
	for si in mi.mesh.get_surface_count():
		var base: Material = mi.mesh.surface_get_material(si)
		if base is BaseMaterial3D:
			var m2: BaseMaterial3D = (base as BaseMaterial3D).duplicate()
			if ot != 0:
				m2.render_priority = clampi(ot, -128, 127)
			if alpha_omit:
				m2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m2.alpha_scissor_threshold = 0.5
			elif m2.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
					and m2.albedo_color.a < 0.99:
				m2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m2.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
			mi.set_surface_override_material(si, m2)


const SMX_SCROLL := preload("res://re4/SmxScroll.gd")


## The texture movement of a scroll record. Only Id 0 has a payload the GC header names (TexU/TexV at
## 0x88/0x8C); the rotation and swing modes are parsed but not animated rather than guessed at.
## Records with zero speed are the norm — every one of r101's 57 records is Id 0 with no speed — and
## they cost nothing, because the script is attached only where there is something to move.
static func _smx_scroll(mi: MeshInstance3D, sw: Dictionary) -> void:
	if mi.mesh == null or int(sw.get("id", 0)) != 0:
		return
	var u: float = float(sw.get("tex_u", 0.0))
	var v: float = float(sw.get("tex_v", 0.0))
	if is_zero_approx(u) and is_zero_approx(v):
		return
	# the mesh is shared through the cache, so the surfaces that will move get their own copy
	for si in mi.mesh.get_surface_count():
		var base: Material = mi.get_surface_override_material(si)
		if base == null:
			base = mi.mesh.surface_get_material(si)
		if base is BaseMaterial3D:
			mi.set_surface_override_material(si, (base as BaseMaterial3D).duplicate())
	mi.set_script(SMX_SCROLL)
	mi.set("speed", Vector3(u, v, 0.0))


## The BLK streaming table (include/block.h): per-block link records, the trigger areas and the
## connect table that says which blocks stay in MRAM or ARAM while the player stands in an area.
## A room without streaming (r101) has zero blocks and zero areas, and the connect offset is the
## 0xCDCDCDCD fill of an uninitialised field, so the size checks below guard the read.
static func blk_areas(stage: Dictionary) -> Dictionary:
	var out := {"ok": false, "areas": 0, "blocks": 0, "map": {}}
	var das: Dictionary = P.open_container(str(stage.get("path", "")))
	if not das.get("ok", false):
		return out
	var data := PackedByteArray()
	for it in das.get("entries", []):
		if str(it.get("tag", "")) == "BLK":
			data = it["data"]
			break
	if data.size() < 0x18:
		return out
	var n_block := int(data[7])
	var n_area := _blk_u16(data, 8)
	var n_conn := _blk_u16(data, 0x0A)
	var ofs_link := _blk_u32(data, 0x0C)
	var ofs_conn := _blk_u32(data, 0x14)
	out["blocks"] = n_block
	out["areas"] = n_area
	out["boxes"] = _blk_area_boxes(data, n_area)
	if n_block <= 0 or ofs_link + n_block * 0xC > data.size():
		return out
	# the connect record names the block the area stands on (byte 1); the link record of that
	# block lists its neighbours, and the two together are what stays loaded
	var map := {}
	if n_conn > 0 and ofs_conn + n_conn * 0x14 <= data.size():
		for c in n_conn:
			var oc: int = ofs_conn + c * 0x14
			var b := _blk_s8(int(data[oc + 1]))
			if b < 0 or b >= n_block:
				continue
			var set_: Array = [b]
			var ol: int = ofs_link + b * 0xC
			for i in 8:
				var nb := _blk_s8(int(data[ol + 4 + i]))
				if nb >= 0 and nb < n_block and not set_.has(nb):
					set_.append(nb)
			set_.sort()
			map[c] = set_
	out["map"] = map
	out["ok"] = not map.is_empty()
	return out


static func _blk_f32(d: PackedByteArray, o: int) -> float:
	var sp := StreamPeerBuffer.new()
	sp.big_endian = true
	sp.data_array = d.slice(o, o + 4)
	return sp.get_float()


## The trigger volumes of `include/block.h` `BlockArea` (0x38 bytes): the AREA_HIT_DATA at 0x04
## (be_flag, type, then the XZ4 floor / height / four corners), then flags 0x34, areaNo 0x36 and
## the priority slot 0x37. `checkBlockArea` walks these by priority; only the geometry matters
## here, so the box list is returned in file order.
static func _blk_area_boxes(d: PackedByteArray, n_area: int) -> Array:
	var out: Array = []
	var ofs_area := _blk_u32(d, 0x10)
	if n_area <= 0 or ofs_area + n_area * 0x38 > d.size():
		return out
	for k in n_area:
		var o: int = ofs_area + k * 0x38
		var pts: Array = []
		for j in 4:
			pts.append(Vector2(_blk_f32(d, o + 0x14 + 8 * j), _blk_f32(d, o + 0x18 + 8 * j)))
		out.append({
			"type": int(d[o + 0x05]),
			"be": int(d[o + 0x04]),
			"floor": _blk_f32(d, o + 0x08),
			"height": _blk_f32(d, o + 0x0C),
			"points": pts,
			"flags": int(d[o + 0x34]),
			"area": _blk_s8(int(d[o + 0x36])),
			"pri": int(d[o + 0x37]),
		})
	return out


## `areaHitCheck_xz4` of game/area.cpp: a height band plus the inner side of all four edges.
## Returns the trigger area number, or -1 when the point is outside every box.
static func blk_area_at(boxes: Array, pos: Vector3) -> Dictionary:
	var best := {"area": -1, "pri": -1}
	var pri := -1
	var y: float = pos.y + 200.0
	var x: float = pos.x
	var z: float = pos.z
	for b in boxes:
		if int(b["be"]) != 1 or int(b["type"]) != 1 or (int(b["flags"]) & 1) == 0:
			continue
		if y + 100.0 < float(b["floor"]) or y >= float(b["floor"]) + float(b["height"]):
			continue
		var p: Array = b["points"]
		var p0: Vector2 = p[0]
		var p1: Vector2 = p[1]
		var p2: Vector2 = p[2]
		var p3: Vector2 = p[3]
		if (p3.x - p0.x) * (z - p0.y) > (p3.y - p0.y) * (x - p0.x):
			continue
		if (p1.x - p0.x) * (z - p0.y) < (p1.y - p0.y) * (x - p0.x):
			continue
		if (p3.x - p2.x) * (z - p2.y) < (p3.y - p2.y) * (x - p2.x):
			continue
		if (p1.x - p2.x) * (z - p2.y) > (p1.y - p2.y) * (x - p2.x):
			continue
		if int(b["pri"]) >= pri:
			pri = int(b["pri"])
			best = b
	return best


static func _blk_u16(d: PackedByteArray, o: int) -> int:
	return (int(d[o]) << 8) | int(d[o + 1])


static func _blk_u32(d: PackedByteArray, o: int) -> int:
	return (int(d[o]) << 24) | (int(d[o + 1]) << 16) | (int(d[o + 2]) << 8) | int(d[o + 3])


static func _blk_s8(v: int) -> int:
	return v - 256 if v >= 128 else v


## The common SMD of the room: the bin data of the .das, scanned the way a block file is.
static func _common_bins(stage: Dictionary) -> Dictionary:
	var out := {"ok": false, "error": "", "data": PackedByteArray(), "bins": {}, "tag": "das"}
	var path: String = str(stage.get("path", ""))
	if path == "":
		out.error = "no common SMD: the stage has no path"
		return out
	var c: Dictionary = P.open_container(path)
	if not c.get("ok", false):
		out.error = "common SMD: %s" % c.get("error", "")
		return out
	for e in c.entries:
		if e.tag != "SMD":
			continue
		var smd: Dictionary = SL.parse_csmd(e.data)
		if not smd.get("ok", false):
			continue
		var bins := {}
		for b in SL._scan_bins(e.data, smd):
			if b.get("ok", false):
				bins[int(b["id"])] = b
		out.data = e.data
		out.bins = bins
		out.ok = true
		return out
	out.error = "%s holds no SMD that parses" % path.get_file()
	return out


## The room palette: slice 0 of the TPL table of the room's SMD (cSmd::getTplPtr is
## `table + table[id]`). r100 keeps 69 textures there, r120 33; the tables of the .dat blocks
## and the separate TPL entries are stubs, so this is the one real source.
static func _room_textures(stage: Dictionary, stats: Dictionary) -> Array:
	var best: Array = []
	for sm in _das_smds(stage):
		if (sm["palette"] as Array).size() > best.size():
			best = sm["palette"]
	stats["room_texs"] = best.size()
	return best


## Every SMD entry of the archive with its bins and its own palette.
static func _das_smds(stage: Dictionary) -> Array:
	var out: Array = []
	var c: Dictionary = P.open_container(str(stage.get("path", "")))
	if not c.get("ok", false):
		return out
	for e in c.entries:
		if String(e.tag) != "SMD":
			continue
		var data: PackedByteArray = e.data
		var smd: Dictionary = SL.parse_csmd(data)
		if not smd.get("ok", false):
			continue
		var bins := {}
		for b in SL._scan_bins(data, smd):
			if b.get("ok", false):
				bins[int(b["id"])] = b
		var pal: Array = []
		var tbl: int = int(smd["tpl_table"])
		if tbl > 0 and tbl + 4 <= data.size():
			var begin: int = tbl + P.be_u32(data, tbl)
			if begin >= 0 and begin + 12 <= data.size():
				pal = TP.palette_textures(data.slice(begin, data.size()))
		out.append({"index": int(e.index), "data": data, "smd": smd, "bins": bins, "palette": pal})
	return out


static func _tpl_bytes(data: PackedByteArray, offsets: Array, id: int) -> PackedByteArray:
	if id < 0 or id >= offsets.size():
		return PackedByteArray()
	var start: int = int(offsets[id])
	var end: int = int(offsets[id + 1]) if id + 1 < offsets.size() else data.size()
	if start < 0 or start >= data.size():
		return PackedByteArray()
	return data.slice(start, mini(end, data.size()))


## One line per block for a log.
static func describe(res: Dictionary, stage: Dictionary) -> Array:
	var out: Array = []
	out.append("records %d, placed %d, without a bin %d, meshes %d, palettes %d, triangles %d" % [
			res.stats.records, res.stats.placed, res.stats.no_bin, res.stats.meshes,
			res.stats.tpls, res.stats.triangles])
	var root: Node3D = res.root
	if root != null:
		out.append("nodes: %d" % root.get_child_count())
	out.append_array(SL.describe(stage))
	return out

## A palette entry that decodes to one flat black colour is filler, not art: the debug rooms write
## the same eight bytes over every slot they do not ship. Sampled sparsely, because the whole point
## is to catch a constant image cheaply.
static func _is_flat_black(t) -> bool:
	if not (t is Texture2D):
		return false
	var img: Image = (t as Texture2D).get_image()
	if img == null:
		return false
	var w: int = img.get_width()
	var h: int = img.get_height()
	@warning_ignore("integer_division")
	var sy: int = maxi(1, h / 8)
	@warning_ignore("integer_division")
	var sx: int = maxi(1, w / 8)
	for y in range(0, h, sy):
		for x in range(0, w, sx):
			var c: Color = img.get_pixel(x, y)
			if maxf(c.r, maxf(c.g, c.b)) > 0.02:
				return false
	return true


static var _grey: Texture2D = null


## One shared neutral swatch: what the importer draws where the data has no colour at all.
static func _grey_tex() -> Texture2D:
	if _grey == null:
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.42, 0.42, 0.42, 1.0))
		_grey = ImageTexture.create_from_image(img)
	return _grey


## What an empty slot becomes when the option asks for see-through instead of grey: in r120 the
## two empty palette entries are the police car's windows, and a neutral grey plate there reads as
## a metal door. Whether the alpha is actually used is the material's decision, not this one's.
static var _alpha: Texture2D = null

static func _alpha_tex() -> Texture2D:
	if _alpha == null:
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		_alpha = ImageTexture.create_from_image(img)
	return _alpha


## Replaces the filler entries of a palette with the neutral swatch and counts them.
static func _substitute_empty(pal: Array, stats: Dictionary, transparent := false) -> Array:
	var out: Array = []
	var ids: Array = []
	for i in pal.size():
		var t: Variant = pal[i]
		if _is_flat_black(t):
			stats.empty_tex = int(stats.empty_tex) + 1
			ids.append(i)
			out.append(_alpha_tex() if transparent else _grey_tex())
		else:
			out.append(t)
	# the indices stay reachable for the mesh builder: a part that points at one of them is the
	# baked ground shadow of UPDATE-M30.md, not a coloured surface
	stats["stub_ids"] = ids
	return out

## The script's own conditions (r100.cpp). "not10" is the else branch of
## `RsfCheck(G_ROOM_ID, 10) == 0`, i.e. the officers are still alive; "country" is
## `pSys->eff_country != 0`. Both default to the state a fresh room starts in: the room flag
## clear and the country build off, which is what R100Init itself sets on JumpPoint 1.
static func _when_ok(when: String, opts: Dictionary) -> bool:
	match when:
		"not10":
			return not bool(opts.get("room_flag_10", false))
		"country":
			return bool(opts.get("eff_country", false))
	return true

## Loads the SetObjSmd pairs of rg100.cpp: a BIN and a TPL straight from the archive, placed at the
## script's position. A pList entry the script scales to zero is dropped by emptying its prims,
## which makes to_array_mesh skip the part (it already skips empty ones). A model whose `when`
## condition is false is not built at all, the way SetObjSmd is not reached in the game.
static func _script_models(stage: Dictionary, root: Node3D, stats: Dictionary, opts: Dictionary) -> void:
	if str(stage.get("room", "")) != "r100":
		return
	var das: Dictionary = P.open_container(str(stage.get("path", "")))
	if not das.get("ok", false):
		stats.errors.append("script models: %s" % das.get("error", ""))
		return
	var entries: Array = das.get("entries", [])
	var node := Node3D.new()
	node.name = "ScriptModels"
	root.add_child(node)
	for spec in SCRIPT_MODELS:
		if spec.has("when") and not _when_ok(String(spec["when"]), opts):
			stats["script_skipped"] = int(stats.get("script_skipped", 0)) + 1
			continue
		var bi: int = int(spec["bin"]) - 4
		var ti: int = int(spec["tpl"]) - 4
		if bi < 0 or ti < 0 or bi >= entries.size() or ti >= entries.size():
			stats.errors.append("script %s: ARC entry outside the archive" % spec["name"])
			continue
		var m: Dictionary = MB.parse(entries[bi]["data"])
		if not m.ok:
			stats.errors.append("script %s: %s" % [spec["name"], m.error])
			continue
		for h in (spec.get("hide", []) as Array):
			var pi: int = int(h)
			if pi >= 0 and pi < m.parts.size():
				(m.parts[pi] as Dictionary)["prims"] = []
		var texs: Array = []
		if bool(opts.get("textures", true)):
			texs = TP.palette_textures(entries[ti]["data"])
		var mi := MeshInstance3D.new()
		mi.name = String(spec["name"])
		mi.transform = Transform3D(Basis.from_euler(Vector3(0.0, float(spec["ry"]), 0.0),
				EULER_ORDER_ZYX), spec["pos"])
		mi.mesh = MB.to_array_mesh(m, {"textures": texs})
		mi.set_meta("script_model", true)
		# A SetObjSmd object carries its own OT slot (rg100.cpp passes ot_type to the call) and keeps
		# cObj's default LightInfo, which selects every light.
		_smx_apply(mi, int(spec.get("ot", 0)), false, -1)
		if spec.has("ot"):
			mi.set_meta("ot_type", int(spec["ot"]))
		node.add_child(mi)
		stats["script_models"] = int(stats.get("script_models", 0)) + 1
		stats["script_tris"] = int(stats.get("script_tris", 0)) + MB.triangle_count(m)

## The room's own lighting (chunk LIT). cLit holds CutNum sets; the game switches them as the
## player advances (cLightMgr::getCut), so the static import takes the first set only. Every
## record is 0x12C bytes after a 0x104-byte cut header, which falls out of the cut spans:
## Fog of the room's first light cut (cLightEnv+0x08, light.h): type, start, end and the colour.
## The game tints the whole room with it, so the import can hand it to a WorldEnvironment.
## Fog.Type 0 means the cut carries no fog at all.
static func _room_fog(stage: Dictionary, root: Node3D, stats: Dictionary) -> void:
	var das: Dictionary = P.open_container(str(stage.get("path", "")))
	if not das.get("ok", false):
		stats.errors.append("fog: %s" % das.get("error", ""))
		return
	var data: PackedByteArray = PackedByteArray()
	for it in das.get("entries", []):
		if str(it.get("tag", "")) == "LIT" and int(it.get("size", 0)) > 0x200:
			data = it["data"]
			break
	if data.size() < 8:
		return
	var n_cut: int = (data[0] << 8) | data[1]
	if n_cut <= 0 or n_cut > 64 or 4 + n_cut * 4 > data.size():
		return
	var cut: int = _lit_be32(data, 4)
	if cut + 0x18 > data.size():
		return
	var ftype: int = _lit_be32(data, cut + 0x08)
	var f_start: float = _lit_f32(data, cut + 0x0C) * 0.001
	var f_end: float = _lit_f32(data, cut + 0x10) * 0.001
	var col := Color8(int(data[cut + 0x14]), int(data[cut + 0x15]), int(data[cut + 0x16]))
	stats["fog"] = {"type": ftype, "start": f_start, "end": f_end, "color": col}
	if ftype == 0:
		return
	var env := Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = col
	env.fog_light_energy = 1.0
	env.fog_depth_begin = maxf(f_start, 0.1)
	env.fog_depth_end = maxf(f_end, f_start + 1.0)
	env.fog_depth_curve = 1.0
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.name = "RoomFog"
	we.environment = env
	root.add_child(we)
	stats["fog_applied"] = 1


## 20 lights fit 6260 bytes, 19 fit 5960 and 15 fit 4760.
static func _lit_be32(d: PackedByteArray, o: int) -> int:
	return (d[o] << 24) | (d[o + 1] << 16) | (d[o + 2] << 8) | d[o + 3]


static func _lit_f32(d: PackedByteArray, o: int) -> float:
	return PackedByteArray([d[o + 3], d[o + 2], d[o + 1], d[o]]).decode_float(0)


static func _room_lights(stage: Dictionary, root: Node3D, stats: Dictionary,
		opts: Dictionary = {}) -> void:
	var das: Dictionary = P.open_container(str(stage.get("path", "")))
	if not das.get("ok", false):
		stats.errors.append("lights: %s" % das.get("error", ""))
		return
	var data: PackedByteArray = PackedByteArray()
	for it in das.get("entries", []):
		if str(it.get("tag", "")) == "LIT" and int(it.get("size", 0)) > 0x200:
			data = it["data"]
			break
	if data.size() < 8:
		return
	var n_cut: int = (data[0] << 8) | data[1]
	if n_cut <= 0 or n_cut > 64 or 4 + n_cut * 4 > data.size():
		return
	var cut: int = _lit_be32(data, 4)
	var cnt: int = _lit_be32(data, cut + 4) if cut + 8 < data.size() else 0
	if cnt <= 0 or cnt > 64:
		return
	var node := Node3D.new()
	node.name = "RoomLights"
	node.set_meta("cut_count", n_cut)
	node.set_meta("light_count", cnt)
	root.add_child(node)
	var built := 0
	for k in cnt:
		var r: int = cut + 0x104 + k * 0x12C
		if r + 0x1C > data.size():
			break
		var ltype: int = int(data[r + 1])
		var pos := Vector3(_lit_f32(data, r + 4), _lit_f32(data, r + 8), _lit_f32(data, r + 12)) * 0.001
		var rad: float = _lit_f32(data, r + 0x10) * 0.001
		var col := Color8(int(data[r + 0x14]), int(data[r + 0x15]), int(data[r + 0x16]))
		var energy: float = _lit_f32(data, r + 0x18)
		var l: Light3D = null
		if ltype == 5:
			var dl := DirectionalLight3D.new()
			dl.rotation = Vector3(-0.9, 0.6, 0.0)
			l = dl
		elif ltype == 2:
			var om := OmniLight3D.new()
			om.position = pos
			om.omni_range = maxf(rad, 0.5)
			l = om
		elif ltype == 3:
			var sp := SpotLight3D.new()
			sp.position = pos
			sp.spot_range = maxf(rad, 0.5)
			sp.spot_angle = 35.0
			l = sp
		if l == null:
			continue
		l.name = "L%02d_t%d" % [k, ltype]
		# LitSelectMask bit k of an SMX record selects light k of this table (cLightInfo::SelectMask),
		# so the light only reaches an object whose mask keeps that bit.
		l.light_cull_mask = 1 << mini(k, 19)
		l.light_color = col
		l.light_energy = clampf(energy, 0.0, 8.0)
		# The game has no shadow maps: its lights only shade, and every dark area of a room is a
		# baked surface. Godot can cast real shadows from the same records, which is what this
		# switch is for — off by default, because it costs a shadow map per light and the baked
		# sheets then darken twice.
		var sh: bool = bool(opts.get("light_shadows", false))
		l.shadow_enabled = sh
		if sh:
			l.shadow_bias = 0.05
			l.shadow_normal_bias = 2.0
		node.add_child(l)
		built += 1
	stats["lights"] = built

## EtcModel.cpp pairs a few etc models with a palette that lives in their .eff instead of a
## sibling .tpl: an effect file is an ESP_EFF_HEADER (version 0xB) whose object table lists the
## effect models, each an EffEfmEnt carrying the palette offset at 0x08. The pairs below are the
## literal calls of EtcModel.cpp — EspDataLoad over "etNN.eff", then EspGetEfmTplAddr(id).
## Etc ids whose handler is SetLadder: Et06_init and Et08_init (EtcModel.cpp), the HASIGO models.
const ETC_LADDER := [0x06, 0x08]

const ETC_EFF_PAL := {
	0x01: ["et01.eff", 0x04], 0x02: ["et02.eff", 0x04], 0x03: ["et03.eff", 0x0A],
	0x04: ["et04.eff", 0x00], 0x05: ["et05.eff", 0x03], 0x0a: ["et0a.eff", 0x4B],
	0x0b: ["et0b.eff", 0x0D], 0x10: ["et10.eff", 0x0F], 0x11: ["et11.eff", 0x09],
	0x12: ["et12.eff", 0x0B], 0x13: ["et13.eff", 0x0C],
}

## The palette of effect model `efm_id` inside an .eff (eff_sys.cpp EspDataLoad): the header holds
## byte offsets, the object id table at 0x14 gives 8-byte id entries, the offset table at 0x2C the
## entry positions, and the entry's ofsTpl is relative to the entry itself. An empty array when the
## file is not version 0xB or carries no such model.
static func _eff_tpl(d: PackedByteArray, efm_id: int) -> PackedByteArray:
	if d.size() < 0x30 or _be_u32(d, 0) != 0xB:
		return PackedByteArray()
	var ids_at: int = _be_u32(d, 0x14)
	var ofs_at: int = _be_u32(d, 0x2C)
	if ids_at + 4 > d.size() or ofs_at + 4 > d.size():
		return PackedByteArray()
	var n: int = mini(_be_u32(d, ids_at), _be_u32(d, ofs_at))
	for i in n:
		var e := ids_at + 4 + i * 8
		var o := ofs_at + 4 + i * 4
		if e + 2 > d.size() or o + 4 > d.size():
			return PackedByteArray()
		if ((d[e] << 8) | d[e + 1]) != efm_id:
			continue
		var ent: int = ofs_at + _be_u32(d, o)
		if ent + 0x0C > d.size():
			return PackedByteArray()
		var at: int = ent + _be_u32(d, ent + 0x08)
		if at + 4 > d.size():
			return PackedByteArray()
		return d.slice(at)
	return PackedByteArray()


## A big-endian u32 at `o`, 0 past the end.
static func _be_u32(b: PackedByteArray, o: int) -> int:
	if o + 4 > b.size():
		return 0
	return (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3]


## The room's etc list ("ETS", EtcModel.cpp EtcList): count at 0, then 0x28-byte records from
## 0x14: scale (3 floats), angle (3), position in millimetres (3), id (u16) at 0x24 and slot no
## (u16) at 0x26. Each id has its own handler in EtcModel.cpp that picks files out of the "ETM"
## archive, so a record whose bin is absent is marked instead of guessed.
## "EMI" (EmiEntry) holds the barrel/rock route points: type, sub, state, position, rotY.
static func _etc_models(stage: Dictionary, root: Node3D, stats: Dictionary, opts: Dictionary) -> void:
	var das: Dictionary = P.open_container(str(stage.get("path", "")))
	if not das.get("ok", false):
		stats.errors.append("etc: %s" % das.get("error", ""))
		return
	var node := Node3D.new()
	node.name = "EtcModels"
	var box := BoxMesh.new()
	box.size = Vector3(0.4, 2.0, 0.4)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.2)
	box.material = mat
	var marker := MeshInstance3D.new()
	marker.mesh = box
	var recs := 0
	var routes := 0
	var tris := 0
	var skipped := 0
	var no_tpl := 0
	# The ETM archive holds one "et<id>00.bin" per etc model plus a ".tpl" for the textured ones.
	var files := _etc_archive_files(das)
	for it in das.get("entries", []):
		var tag := str(it.get("tag", ""))
		if tag != "ETS" and tag != "EMI":
			continue
		var b: PackedByteArray = it["data"]
		if tag == "ETS" and b.size() >= 0x14:
			var n: int = (b[0] << 8) | b[1]
			for k in n:
				# EtcModel.cpp EtcList: a u16 count, then ETS_DATA records from 0x10, each 0x28
				# bytes: id at +0, no at +2, scale at +4, ang at +0x10, pos at +0x1C. Reading the
				# records from 0x14 instead still lands ang and pos correctly but takes id and no
				# from the *next* record, which put the wrong model on every slot (a door where a
				# ladder stands) and invented a 0xcdcd entry past the end of the list.
				var o := 0x10 + k * 0x28
				if o + 0x28 > b.size():
					break
				var eid: int = (b[o] << 8) | b[o + 1]
				var eno: int = (b[o + 2] << 8) | b[o + 3]
				# ETC_ID_MAX is 106 (0x6a): anything above is filler, not a model.
				if eid >= 0x6A:
					skipped += 1
					continue
				# ETS_DATA (include/etc_model.h:122) is id, no, padding to 0x10, then ang and pos: it has
				# no scale field at all, and every Et*_init passes only &d->pos and &d->ang. Reading the
				# padding at 0x04 put a 0.0001 scale on every etc model, which shrank the house to
				# nothing and left it floating apart from the room.
				var ang := Vector3(_be_f(b, o + 0x10), _be_f(b, o + 0x14), _be_f(b, o + 0x18))
				var pos := Vector3(_be_f(b, o + 0x1C), _be_f(b, o + 0x20), _be_f(b, o + 0x24)) * 0.001
				var built: MeshInstance3D = null
				var bin_name := "et%02x00.bin" % eid
				if files.has(bin_name):
					var m: Dictionary = MB.parse(files[bin_name])
					if m.ok:
						var texs: Array = []
						if bool(opts.get("textures", true)):
							var tpl_name := "et%02x00.tpl" % eid
							if files.has(tpl_name):
								texs = TP.palette_textures(files[tpl_name])
							else:
								# No sibling .tpl: EtcModel.cpp takes those palettes out of the
								# model's own .eff through the effect model table.
								var pair: Variant = ETC_EFF_PAL.get(eid)
								var from_eff := false
								if pair is Array and files.has(String(pair[0])):
									var pt: PackedByteArray = _eff_tpl(files[String(pair[0])], int(pair[1]))
									if pt.size() > 4:
										texs = TP.palette_textures(pt)
										from_eff = true
								if not from_eff:
									no_tpl += 1
						var bb := Basis.from_euler(ang, EULER_ORDER_ZYX)
						# SetLadder (obj13.cpp:55) does not just copy the record angle: it also
						# sets parts->ang.x = -1.9198622 (-110 deg) on the model, which is what
						# stands the ladder up against the wall. Kept as a local tilt before the
						# record angle, the way the object matrix composes with its part matrix.
						if ETC_LADDER.has(eid):
							bb = bb * Basis.from_euler(Vector3(-1.9198622, 0.0, 0.0), EULER_ORDER_ZYX)
						built = MeshInstance3D.new()
						built.transform = Transform3D(bb, pos)
						built.mesh = MB.to_array_mesh(m, {"textures": texs})
						tris += MB.triangle_count(m)
				if built == null:
					built = marker.duplicate()
					built.position = pos
					built.rotation.y = ang.y
					skipped += 1
				built.name = "et%02x_%02x" % [eid, eno]
				built.set_meta("ets_id", eid)
				built.set_meta("ets_no", eno)
				node.add_child(built)
				recs += 1
		if tag == "EMI" and b.size() >= 8:
			var n2: int = (b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3]
			for k2 in n2:
				var o2 := 8 + k2 * 0x40
				if o2 + 0x14 > b.size():
					break
				# "EMI" is a route table (barrel and rock points), not geometry: the game never
				# draws it. A 2 m yellow box per point drowned the whole room in markers, so the
				# points are only counted unless emi_markers is asked for explicitly.
				routes += 1
				if not bool(opts.get("emi_markers", false)):
					continue
				var mi2: MeshInstance3D = marker.duplicate()
				mi2.name = "emi%02d_t%d" % [k2, b[o2]]
				mi2.position = Vector3(_be_f(b, o2 + 4), _be_f(b, o2 + 8), _be_f(b, o2 + 12)) * 0.001
				mi2.set_meta("emi_type", b[o2])
				node.add_child(mi2)
	if recs + routes == 0:
		return
	root.add_child(node)
	stats["etc_models"] = recs
	stats["emi_routes"] = routes
	stats["etc_tris"] = tris
	stats["etc_skipped"] = skipped
	stats["etc_no_tpl"] = no_tpl


## The room's ETM archive as {file name: bytes}. parse_etm reports each member's label, and that
## label is exactly what EtcModel.cpp passes to GetEtcAddr ("et0100.bin", "et06.eff", ...), so the
## etc builder can find a model by etc id without guessing at offsets.
static func _etc_archive_files(das: Dictionary) -> Dictionary:
	var out := {}
	for it in das.get("entries", []):
		if str(it.get("tag", "")) != "ETM":
			continue
		var arc: Dictionary = P.parse_etm(it["data"])
		if not arc.get("ok", false):
			continue
		for f in arc.get("items", []):
			out[String(f["label"])] = f["data"]
	return out


## A big-endian float at `o`; the room files store every float that way.
static func _be_f(b: PackedByteArray, o: int) -> float:
	if o + 4 > b.size():
		return 0.0
	var t := PackedByteArray([b[o + 3], b[o + 2], b[o + 1], b[o]])
	return t.decode_float(0)


## The room's collision mesh from the SAT entry: the surface the game itself walks on, grouped the
## way atari.h groups it, floors [0, nA), slopes [nA, nA + nB) and walls the rest. It is drawn
## unshaded and see-through so it can be laid over the imported geometry and compared with it.
static func _sat_collision(stage: Dictionary, root: Node3D, stats: Dictionary) -> void:
	var das: Dictionary = P.open_container(str(stage.get("path", "")))
	if not das.get("ok", false):
		stats.errors.append("sat: %s" % das.get("error", ""))
		return
	var data := PackedByteArray()
	for it in das.get("entries", []):
		if str(it.get("tag", "")) == "SAT" and int(it.get("size", 0)) > 0x40:
			data = it["data"]
			break
	if data.size() < 0x14:
		stats.errors.append("sat: no SAT entry")
		return
	var starts: Array = []
	if (int(data[0]) & 0x80) != 0:
		# cSatHeader: u8 version with bit7 set, then u32 offsets from the start of the header
		for k in 16:
			if 4 + (k + 1) * 4 > data.size():
				break
			var o: int = _sat_u32(data, 4 + k * 4)
			if o == 0 or o + 0x14 > data.size():
				break
			starts.append(o)
	else:
		starts.append(0)
	if starts.is_empty():
		stats.errors.append("sat: header holds no files")
		return
	var node := Node3D.new()
	node.name = "CollisionMesh"
	root.add_child(node)
	var polys := 0
	for si in starts.size():
		polys += _sat_file(node, data, int(starts[si]), si)
	stats.sat_files = starts.size()
	stats.sat_polys = polys


## The room's walkable floor taken from the SAT collision. An outdoor room of this game keeps its
## ground art in a .dat block beside the .das, and r101 has no such block, so the floor the player
## walks on is the only ground the archive describes. The floor group of the collision is that
## surface; it is built solid and lit, not as the see-through overlay _sat_collision draws, and it
## is marked sat_ground so a scene can tell it apart from real art.
static func _sat_ground(stage: Dictionary, root: Node3D, stats: Dictionary, opts: Dictionary) -> void:
	var das: Dictionary = P.open_container(str(stage.get("path", "")))
	if not das.get("ok", false):
		stats.errors.append("sat ground: %s" % das.get("error", ""))
		return
	var data := PackedByteArray()
	for it in das.get("entries", []):
		if str(it.get("tag", "")) == "SAT" and int(it.get("size", 0)) > 0x40:
			data = it["data"]
			break
	if data.size() < 0x14:
		stats.errors.append("sat ground: no SAT entry")
		return
	var starts: Array = []
	if (int(data[0]) & 0x80) != 0:
		for k in 16:
			if 4 + (k + 1) * 4 > data.size():
				break
			var o: int = _sat_u32(data, 4 + k * 4)
			if o == 0 or o + 0x14 > data.size():
				break
			starts.append(o)
	else:
		starts.append(0)
	# the drawn plate is optional: sat_collision on its own builds only the physics body
	var want_mesh := bool(opts.get("sat_ground", false))
	var faces := PackedVector3Array()
	var node := Node3D.new()
	node.name = "SATGround"
	if want_mesh:
		root.add_child(node)
	var tint := Color.from_string(str(opts.get("sat_ground_colour", "#c8c2b4")), Color(0.78, 0.76, 0.70))
	# The ground art is not in the archive, but the room's floor art is: its houses and paths are
	# drawn with textures the palette already carries. Auto mode takes the material of the widest
	# flat work already built, so the floor inherits exactly the art the game puts on floors.
	var tile: float = maxf(float(opts.get("sat_ground_tile", 4.0)), 0.5)
	var tex: Texture2D = _sat_ground_texture(root, _room_textures(stage, stats), opts)
	var mat := StandardMaterial3D.new()
	mat.resource_name = "sat_ground"
	mat.albedo_color = tint
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3.ONE
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	var tris := 0
	var polys := 0
	for si in starts.size():
		var base := int(starts[si])
		var n_vtx := _sat_u16(data, base + 0x02)
		var n_nrm := _sat_u16(data, base + 0x04)
		var n_edge := _sat_u16(data, base + 0x06)
		var n_poly := _sat_u16(data, base + 0x0A)
		var n_floor := _sat_u16(data, base + 0x0C)
		# The floor group alone is a flat plate. The village in the game stands on ground that
		# rises around it, and the collision keeps exactly that relief in its slope group, which
		# follows the floors in the same polygon table. Floors only is what made the room read as
		# a poured table with houses standing on it, so the slopes are drawn by default.
		var n_slope: int = 0
		if bool(opts.get("sat_ground_slopes", true)):
			n_slope = _sat_u16(data, base + 0x0E)
		var n_pick := n_floor + n_slope
		if n_pick > n_poly:
			n_pick = n_poly
		if n_vtx <= 0 or n_pick <= 0:
			continue
		var p_vtx := base + 0x14
		var p_poly := p_vtx + (n_vtx + n_nrm + n_edge) * 12
		if p_poly + n_poly * 0x14 > data.size():
			continue
		var verts := PackedVector3Array()
		verts.resize(n_vtx)
		for i in n_vtx:
			var o := p_vtx + i * 12
			verts[i] = Vector3(_sat_f32(data, o), _sat_f32(data, o + 4), _sat_f32(data, o + 8)) * 0.001
		var arr := PackedVector3Array()
		var idx := PackedInt32Array()
		var uvs := PackedVector2Array()
		var nrms := PackedVector3Array()
		var cols := PackedColorArray()
		var used := {}
		for k in n_pick:
			var o := p_poly + k * 0x14
			var a := _sat_u16(data, o)
			var b := _sat_u16(data, o + 2)
			var c := _sat_u16(data, o + 4)
			if a >= n_vtx or b >= n_vtx or c >= n_vtx:
				continue
			var va: Vector3 = verts[a]
			var vb: Vector3 = verts[b]
			var vc: Vector3 = verts[c]
			var nrm: Vector3 = (vb - va).cross(vc - va)
			nrm = nrm.normalized() if nrm.length_squared() > 1e-12 else Vector3.UP
			if nrm.y < 0.0:
				nrm = -nrm
			# a deterministic tone break-up per triangle: one flat slab of colour reads as a poured
			# plate, while slight variation reads as ground and survives a rebuild unchanged
			var mid: Vector3 = (va + vb + vc) / 3.0
			var h: float = fposmod(sin(mid.x * 12.9898 + mid.z * 78.233) * 43758.5453, 1.0)
			var tone := Color(0.84 + h * 0.24, 0.83 + h * 0.24, 0.78 + h * 0.22, 1.0)
			faces.append(va)
			faces.append(vb)
			faces.append(vc)
			for v in [a, b, c]:
				if not used.has(v):
					used[v] = arr.size()
					var p: Vector3 = verts[v]
					arr.append(p)
					uvs.append(Vector2(p.x / tile, p.z / tile))
					nrms.append(nrm)
					cols.append(tone)
				idx.append(int(used[v]))
			polys += 1
		if idx.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = arr
		arrays[Mesh.ARRAY_INDEX] = idx
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_NORMAL] = nrms
		arrays[Mesh.ARRAY_COLOR] = cols
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, mat)
		@warning_ignore("integer_division")
		tris += idx.size() / 3
		if not want_mesh:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Ground%d" % si
		mi.mesh = mesh
		mi.set_meta("sat_ground", true)
		node.add_child(mi)
	stats.sat_ground_polys = polys
	stats.sat_ground_tris = tris
	# The same triangles become the physics of the ground: the game walks on exactly this floor and
	# slope group, so a body built from them is the room's walkable surface rather than a guess. A
	# concave shape carries the relief as it is, without the convex hull a plain shape would add.
	if bool(opts.get("sat_collision", false)) and not faces.is_empty():
		var body := StaticBody3D.new()
		body.name = "SATBody"
		body.set_meta("sat_collision", true)
		var shape := ConcavePolygonShape3D.new()
		# the room's triangles wind the other way round (geometric normals opposite to the vertex
		# normals all over this data), and a concave shape is one-sided by default, so a body dropped
		# from above fell straight through. Collide with both sides of the floor.
		shape.backface_collision = true
		shape.set_faces(faces)
		var cs := CollisionShape3D.new()
		cs.name = "SATShape"
		cs.shape = shape
		body.add_child(cs)
		root.add_child(body)
		@warning_ignore("integer_division")
		stats.sat_collision_faces = faces.size() / 3
	if not want_mesh:
		node.free()
	elif polys == 0:
		node.queue_free()


## The art the room itself puts on its floors: the material of the widest flat work already built,
## which in an outdoor room is the ground-level floor of its houses and paths. `sat_ground_tex`
## overrides it with a palette index; -1 means auto. The widest flat thing in an elevated room is the
## bridge deck, so the auto pick only accepts slabs that sit near the lowest surface of the room.
static func _sat_ground_texture(root: Node3D, room_pal: Array, opts: Dictionary) -> Texture2D:
	var idx: int = int(opts.get("sat_ground_tex", -1))
	if idx >= 0 and idx < room_pal.size():
		return room_pal[idx] as Texture2D
	var flats: Array = []
	var base: Array = [INF]
	_collect_flats(root, Transform3D.IDENTITY, flats, base)
	var base_y: float = float(base[0])
	var best := 0.0
	var out: Texture2D = null
	var fallback_best := 0.0
	var fallback: Texture2D = null
	for f in flats:
		var flat: float = float(f["flat"])
		if flat > fallback_best:
			fallback_best = flat
			fallback = f["tex"] as Texture2D
		if float(f["bottom"]) > base_y + 3.0:
			continue
		if flat > best:
			best = flat
			out = f["tex"] as Texture2D
	if out == null:
		out = fallback
	if out == null and not room_pal.is_empty():
		out = room_pal[0] as Texture2D
	return out


## Every flat, opaque work below `n` with its art, its width and the world height of its bottom; the
## lowest surface of the room lands in `base[0]`.
static func _collect_flats(n: Node, xf: Transform3D, out: Array, base: Array) -> void:
	for c in n.get_children():
		var cx: Transform3D = xf
		if c is Node3D:
			cx = xf * (c as Node3D).transform
		var mi := c as MeshInstance3D
		if mi != null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var box: AABB = mi.mesh.get_aabb()
			var bottom: float = (cx * box).position.y
			if bottom < float(base[0]):
				base[0] = bottom
			if box.size.y <= 2.0:
				var m := mi.mesh.surface_get_material(0) as StandardMaterial3D
				if m != null and m.albedo_texture != null \
						and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
						and m.albedo_color.a >= 0.99 \
						and not String(m.resource_name).begins_with("shadow"):
					out.append({"tex": m.albedo_texture, "flat": maxf(box.size.x, box.size.z),
							"bottom": bottom})
		_collect_flats(c, cx, out, base)


static func _sat_u16(d: PackedByteArray, o: int) -> int:
	return (d[o] << 8) | d[o + 1]


static func _sat_u32(d: PackedByteArray, o: int) -> int:
	return (d[o] << 24) | (d[o + 1] << 16) | (d[o + 2] << 8) | d[o + 3]


static func _sat_f32(d: PackedByteArray, o: int) -> float:
	var b := PackedByteArray()
	b.resize(4)
	b[0] = d[o + 3]
	b[1] = d[o + 2]
	b[2] = d[o + 1]
	b[3] = d[o]
	return b.decode_float(0)


## One cSatFile: its three polygon groups become three surfaces of a single mesh.
static func _sat_file(parent: Node3D, d: PackedByteArray, base: int, index: int) -> int:
	var n_vtx := _sat_u16(d, base + 0x02)
	var n_nrm := _sat_u16(d, base + 0x04)
	var n_edge := _sat_u16(d, base + 0x06)
	var n_poly := _sat_u16(d, base + 0x0A)
	var n_floor := _sat_u16(d, base + 0x0C)
	var n_slope := _sat_u16(d, base + 0x0E)
	if n_vtx <= 0 or n_poly <= 0:
		return 0
	var p_vtx := base + 0x14
	var p_poly := p_vtx + (n_vtx + n_nrm + n_edge) * 12
	if p_poly + n_poly * 0x14 > d.size():
		return 0
	var verts := PackedVector3Array()
	verts.resize(n_vtx)
	for i in n_vtx:
		var o := p_vtx + i * 12
		verts[i] = Vector3(_sat_f32(d, o), _sat_f32(d, o + 4), _sat_f32(d, o + 8)) * 0.001
	var groups: Array = [[], [], []]
	for k in n_poly:
		var o := p_poly + k * 0x14
		var a := _sat_u16(d, o)
		var b := _sat_u16(d, o + 2)
		var c := _sat_u16(d, o + 4)
		if a >= n_vtx or b >= n_vtx or c >= n_vtx:
			continue
		var g := 2
		if k < n_floor:
			g = 0
		elif k < n_floor + n_slope:
			g = 1
		var sub: Array = groups[g]
		sub.append(Vector3i(a, b, c))
	var mesh := ArrayMesh.new()
	var colours := [Color(0.25, 0.85, 0.35, 0.35), Color(0.90, 0.80, 0.20, 0.35), Color(0.90, 0.35, 0.30, 0.35)]
	var names := ["floor", "slope", "wall"]
	for g in 3:
		var tris: Array = groups[g]
		if tris.is_empty():
			continue
		var arr := PackedVector3Array()
		arr.resize(tris.size() * 3)
		for t in tris.size():
			var tri: Vector3i = tris[t]
			arr[t * 3] = verts[tri.x]
			arr[t * 3 + 1] = verts[tri.y]
			arr[t * 3 + 2] = verts[tri.z]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = arr
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat := StandardMaterial3D.new()
		mat.resource_name = str(names[g])
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = colours[g]
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		# drawn through the geometry on purpose: the collision lies on the floor and inside the
		# shell of the room, so an overlay is the only way to compare the two
		mat.no_depth_test = true
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	var mi := MeshInstance3D.new()
	mi.name = "SAT%d" % index
	mi.mesh = mesh
	mi.set_meta("sat_floor", n_floor)
	mi.set_meta("sat_slope", n_slope)
	mi.set_meta("sat_wall", n_poly - n_floor - n_slope)
	parent.add_child(mi)
	return n_poly
