@tool
class_name Re4Mesh
extends RefCounted
## ModelData ("BIN") mesh parser and Godot mesh builder, step 3 of the importer.
##
## A port of tools/motion/meshbin.py plus the parts the exporter leaves to the renderer:
## the display lists are decoded into index triples, deduplicated into an indexed mesh, and either
## handed back as plain arrays or pushed into an ArrayMesh (optionally skinned to a Skeleton3D
## whose bones are the model parts, as MakeWeightPalette and CalcSk1_x build them).
##
## Layout (include/model.h ModelData; meshbin.py):
##   0x00 pHead  0x04 0  0x08 x8  0x0C pClr  0x10 pTex  0x14 pWeight
##   0x18 wPalNum u8 | nParts u8 | nDl u16      0x1C pParts  0x20 flags  0x24 nTex
##   0x28 shift u8 | 0 | wExtNum u16 | 0x2C shapeOfs
##   0x30 pVtx  0x34 pNrm  0x38 nVtx u16 | nNrm u16  0x3C version
##   0x40 blendOfs  0x44 flipOfs                (version 0x20030818 only)
##
## Vertex attributes: position s16 x3 + a weight-palette index, normal s8 x3 or s16 x3, colour is an
## index into the u32 RGBA array, texcoords s16 by 1/256.

const ALIGN := 0x20
const VERSION_NEW := 0x20030818
const VERSION_OLD := 0x20010801
const FLAG_TEX_S16_CLR := 0x80000000   ## s16 texcoords and a colour array (all disc models)
const FLAG_NRM_S8 := 0x20000000        ## compressed normals, 1/64
const OP_QUADS := 0x80
const OP_TRIANGLES := 0x90
const OP_STRIP := 0x98
const SHADOW_ALPHA := 0.55
const SOFT_ALPHA_BLEND := 0.15           ## share of half-transparent texels above which a cut-out blends
static var _vary_cache := {} ## strength of the baked ground shadows (material_untextured)
static var _grad_cache := {} ## share of half-transparent texels, per texture
const MM := 0.001                      ## the game works in millimetres, Godot here in metres
## cModel::CullMode (include/model.h:494, set from cSmxWork.CullMode): the game turns it into a
## GX cull mode in trans.cpp:1158 - 0 -> GX_CULL_BACK, 1 -> GX_CULL_FRONT, 2 -> GX_CULL_NONE.
const CULL_BACK_MODE := 0
const CULL_FRONT_MODE := 1
const CULL_NONE_MODE := 2


# ---------------------------------------------------------------------------------------------
# big-endian reads (an inner class cannot see this script's class_name, so they live here)
# ---------------------------------------------------------------------------------------------

static func be16(d: PackedByteArray, p: int) -> int:
	return (d[p] << 8) | d[p + 1]


static func be32(d: PackedByteArray, p: int) -> int:
	return (d[p] << 24) | (d[p + 1] << 16) | (d[p + 2] << 8) | d[p + 3]


static func s16(d: PackedByteArray, p: int) -> int:
	var v := be16(d, p)
	return v - 0x10000 if v >= 0x8000 else v


static func s8(d: PackedByteArray, p: int) -> int:
	var v: int = d[p]
	return v - 0x100 if v >= 0x80 else v


static func bef32(d: PackedByteArray, p: int) -> float:
	# Godot's decode_float reads little endian, the disc is big endian
	var b: PackedByteArray = d.slice(p, p + 4)
	b.reverse()
	return b.decode_float(0)


# ---------------------------------------------------------------------------------------------
# parse
# ---------------------------------------------------------------------------------------------

## Parses a ModelData file. Returns {ok, error, ...}; on success the keys are
## version, flags, shift, n_tex, nrm_s8, heads, vtx, nrm, clr, tex, weights, parts, blend, flip.
static func parse(d: PackedByteArray) -> Dictionary:
	var res := {"ok": false, "error": ""}
	if d.size() < 0x40:
		res.error = "ModelData: %d bytes is shorter than the header" % d.size()
		return res
	var p_head := be32(d, 0x00)
	var x4 := be32(d, 0x04)
	var _x8 := be32(d, 0x08)
	var p_clr := be32(d, 0x0C)
	var p_tex := be32(d, 0x10)
	var p_weight := be32(d, 0x14)
	var w_pal_num: int = d[0x18]
	var n_parts: int = d[0x19]
	var n_dl := be16(d, 0x1A)
	var p_parts := be32(d, 0x1C)
	var flags := be32(d, 0x20)
	var n_tex := be32(d, 0x24)
	var shift: int = d[0x28]
	var w_ext := be16(d, 0x2A)
	var shape_ofs := be32(d, 0x2C)
	var p_vtx := be32(d, 0x30)
	var p_nrm := be32(d, 0x34)
	var n_vtx := be16(d, 0x38)
	var n_nrm := be16(d, 0x3A)
	var version := be32(d, 0x3C)
	if p_clr & 0x80000000:
		res.error = "ModelData: header is a memory image (relocated), expected file offsets"
		return res
	if version != VERSION_NEW and version != VERSION_OLD:
		res.error = "ModelData: unknown version %x" % version
		return res
	if x4 != 0:
		res.error = "ModelData: header padding at 0x04 is %x" % x4
		return res
	if not (flags & FLAG_TEX_S16_CLR):
		res.error = "ModelData: flags %x without a colour array / s16 texcoords" % flags
		return res
	var hdr_size := 0x48 if version == VERSION_NEW else 0x40
	var blend_ofs := 0
	var flip_ofs := 0
	if version == VERSION_NEW:
		blend_ofs = be32(d, 0x40)
		flip_ofs = be32(d, 0x44)
	if hdr_size > d.size() or p_head < hdr_size or p_head > d.size():
		res.error = "ModelData: parts header at %x of %x" % [p_head, d.size()]
		return res

	# sections must come in the order the exporter writes them; the end of each is the start of
	# the next, which is what the padding checks below rely on
	var secs := {"head": p_head, "vtx": p_vtx, "nrm": p_nrm, "clr": p_clr, "tex": p_tex,
			"wgt": p_weight, "parts": p_parts}
	if shape_ofs:
		secs["shape"] = shape_ofs
	if blend_ofs:
		secs["blend"] = blend_ofs
	if flip_ofs:
		secs["flip"] = flip_ofs
	var order: Array = secs.keys()
	order.sort_custom(func(a, b): return secs[a] < secs[b])
	var expect: Array = ["head", "vtx", "nrm"]
	if shape_ofs:
		expect.append("shape")
	expect.append_array(["clr", "tex", "wgt", "parts"])
	if blend_ofs:
		expect.append("blend")
	if flip_ofs:
		expect.append("flip")
	if order != expect:
		res.error = "ModelData: section order %s, expected %s" % [order, expect]
		return res
	var ends := {}
	for i in order.size():
		var name: String = order[i]
		ends[name] = secs[order[i + 1]] if i + 1 < order.size() else d.size()

	# parts records: 16 bytes each, parent 0xFF = this model
	if p_head + 16 * n_parts > d.size():
		res.error = "ModelData: %d part records at %x run past the file" % [n_parts, p_head]
		return res
	var heads: Array = []
	for i in n_parts:
		var p := p_head + 16 * i
		heads.append({"parts_no": int(d[p]), "parent": int(d[p + 1]),
				"center": Vector3(bef32(d, p + 4), bef32(d, p + 8), bef32(d, p + 12))})

	# vertices: s16 x3 + the weight-palette (matrix) index
	if p_vtx + 8 * n_vtx > d.size() or p_nrm + (4 if flags & FLAG_NRM_S8 else 8) * n_nrm > d.size():
		res.error = "ModelData: %d vertices at %x / %d normals at %x run past the file" % [n_vtx, p_vtx, n_nrm, p_nrm]
		return res
	var vtx := PackedInt32Array()
	vtx.resize(n_vtx * 4)
	for i in n_vtx:
		var p := p_vtx + 8 * i
		vtx[i * 4] = s16(d, p)
		vtx[i * 4 + 1] = s16(d, p + 2)
		vtx[i * 4 + 2] = s16(d, p + 4)
		vtx[i * 4 + 3] = be16(d, p + 6)
	var nrm := PackedInt32Array()
	nrm.resize(n_nrm * 4)
	for i in n_nrm:
		if flags & FLAG_NRM_S8:
			var p := p_nrm + 4 * i
			nrm[i * 4] = s8(d, p)
			nrm[i * 4 + 1] = s8(d, p + 1)
			nrm[i * 4 + 2] = s8(d, p + 2)
			nrm[i * 4 + 3] = 0
		else:
			var p := p_nrm + 8 * i
			nrm[i * 4] = s16(d, p)
			nrm[i * 4 + 1] = s16(d, p + 2)
			nrm[i * 4 + 2] = s16(d, p + 4)
			nrm[i * 4 + 3] = 0

	# weight palette (MakeWeightPalette / MakeWeightPaletteExt)
	var weights: Array = []
	var wsize := 12 if w_ext > 0xFF else 8
	var wcount := w_ext if w_ext > 0xFF else w_pal_num
	if p_weight + wsize * wcount > d.size():
		res.error = "ModelData: %d weight records at %x run past the file" % [wcount, p_weight]
		return res
	for i in wcount:
		var p := p_weight + wsize * i
		var ids := PackedInt32Array([d[p], d[p + 1], d[p + 2]])
		var wht := PackedInt32Array([0, 0, 0, 0])
		var num := 0
		if wsize == 12:
			num = be16(d, p + 6)
			for k in 4:
				wht[k] = d[p + 8 + k]
		else:
			num = int(d[p + 3])
			for k in 4:
				wht[k] = d[p + 4 + k]
		weights.append({"ids": ids, "num": num, "wht": wht})

	# display lists: a 0x20 header per part, then GX opcodes {op, u16 count, count x 4 u16 indices}
	var parts: Array = []
	var o := p_parts
	var max_clr := -1
	var max_tex := -1
	for k in n_dl:
		if o + 0x20 > d.size():
			res.error = "ModelData: part %d header at %x is past the end" % [k, o]
			return res
		var size := be32(d, o + 0x18)
		var n_poly := be32(d, o + 0x1C)
		var end := o + 0x20 + size
		if size & (ALIGN - 1) or end > int(ends["parts"]) or end > d.size():
			res.error = "ModelData: part %d display list size %x at %x of %x" % [k, size, o, d.size()]
			return res
		var part := {"flags": int(d[o + 0x0B]), "tex_id": int(d[o + 0x0C]), "bump_tex": int(d[o + 0x0D]),
				"alpha_tex": int(d[o + 0x0E]), "spec_tex": int(d[o + 0x0F]),
				"spec_rgb": [d[o + 0x10], d[o + 0x11], d[o + 0x12]], "spec_type": int(d[o + 0x13]),
				"alpha_ref": int(d[o + 0x14]), "spec_pow": int(d[o + 0x15]), "n_poly": n_poly,
				"size": size, "prims": []}
		var p := o + 0x20
		while p < end:
			var op: int = d[p]
			if op == 0:
				break
			if not ((op & 0xF8) in [OP_QUADS, OP_TRIANGLES, OP_STRIP]) or (op & 7) != 0:
				res.error = "ModelData: part %d opcode %x at %x" % [k, op, p]
				return res
			var n := be16(d, p + 1)
			p += 3
			if p + 8 * n > end:
				res.error = "ModelData: part %d: %d vertices at %x run past the display list" % [k, n, p]
				return res
			var verts := PackedInt32Array()
			verts.resize(n * 4)
			for i in n:
				var q := p + 8 * i
				var a := be16(d, q)
				var b := be16(d, q + 2)
				var c := be16(d, q + 4)
				var t := be16(d, q + 6)
				if a >= n_vtx or b >= n_nrm:
					res.error = "ModelData: part %d vertex index (%d, %d) of (%d, %d)" % [k, a, b, n_vtx, n_nrm]
					return res
				verts[i * 4] = a
				verts[i * 4 + 1] = b
				verts[i * 4 + 2] = c
				verts[i * 4 + 3] = t
				max_clr = maxi(max_clr, c)
				max_tex = maxi(max_tex, t)
			part.prims.append({"op": op, "verts": verts})
			p += 8 * n
		parts.append(part)
		o = end

	# the colour and texcoord arrays are only as long as the display lists need
	var clr := PackedInt32Array()
	if max_clr >= 0:
		if p_clr + 4 * (max_clr + 1) > d.size():
			res.error = "ModelData: colour %d at %x is past the end" % [max_clr, p_clr]
			return res
		for i in max_clr + 1:
			clr.append(be32(d, p_clr + 4 * i))
	var tex := PackedInt32Array()
	if max_tex >= 0:
		if p_tex + 4 * (max_tex + 1) > d.size():
			res.error = "ModelData: texcoord %d at %x is past the end" % [max_tex, p_tex]
			return res
		for i in max_tex + 1:
			tex.append(s16(d, p_tex + 4 * i))
			tex.append(s16(d, p_tex + 4 * i + 2))


	# blend table (dst, a, c, percent) and the per-part flip flags: unused by the mesh, kept so a
	# round trip stays possible
	var blend: Array = []
	if blend_ofs:
		var cnt := be32(d, blend_ofs)
		for i in cnt:
			var p := blend_ofs + 4 + 8 * i
			blend.append([be16(d, p), be16(d, p + 2), be16(d, p + 4), be16(d, p + 6)])
	var flip := PackedInt32Array()
	if flip_ofs:
		for i in n_parts:
			flip.append(be16(d, flip_ofs + 4 + 2 * i))

	# shape (morph) table at model + 0x2C: cModelInfo::CalculateShape_new adds the listed deltas to
	# the vertex buffer, scaled by the channel weight. The table is a list of {u32 ofs from the
	# table, s32 count}; the deltas sit at table + ofs as count x {u16 vertex, s16 dx, dy, dz}, in
	# the same integer units as the s16 vertices. A shape motion names a shape by its index here.
	var shapes: Array = []
	if shape_ofs:
		var lim: int = int(ends["shape"])
		var tbl := shape_ofs + 4
		var n_sh := 0
		while tbl + 8 * n_sh + 8 <= lim:
			var o_rel := be32(d, tbl + 8 * n_sh)
			var cnt := int(be32(d, tbl + 8 * n_sh + 4))
			if cnt < 0 or cnt > 4 * n_vtx:
				break
			if o_rel < 8 * (n_sh + 1) or tbl + o_rel + 8 * cnt > lim:
				break
			n_sh += 1
		var scl: float = MM / float(1 << shift)
		for i in n_sh:
			var base := tbl + be32(d, tbl + 8 * i)
			var cnt2 := int(be32(d, tbl + 8 * i + 4))
			var one: Array = []
			for k in cnt2:
				var q := base + 8 * k
				var vi := be16(d, q)
				if vi >= n_vtx:
					continue
				one.append([vi, Vector3(s16(d, q + 2), s16(d, q + 4), s16(d, q + 6)) * scl])
			shapes.append(one)

	return {"ok": true, "error": "", "version": version, "flags": flags, "shift": shift,
			"n_tex": n_tex, "nrm_s8": (flags & FLAG_NRM_S8) != 0, "heads": heads, "vtx": vtx,
			"nrm": nrm, "clr": clr, "tex": tex, "weights": weights, "parts": parts,
			"blend": blend, "flip": flip, "n_vtx": n_vtx, "n_nrm": n_nrm, "shapes": shapes}


# ---------------------------------------------------------------------------------------------
# geometry
# ---------------------------------------------------------------------------------------------

## Triangle corners of a part as (pos, nrm, clr, tex) index quadruples. The display lists wind
## front faces counter-clockwise (GX's convention, and it matches the vertex normals: 2517 of 2519
## triangles on pl00), while Godot's front face is clockwise - measured, not assumed: a CCW triangle
## is dropped by CULL_BACK and the same triangle wound CW draws. So each triangle is emitted with
## its last two corners swapped; without that every model renders inside out.
static func triangles(part: Dictionary) -> Array:
	var out: Array = []
	for prim in part.prims:
		var v: PackedInt32Array = prim.verts
		@warning_ignore("integer_division")
		var n := v.size() / 4
		match prim.op:
			OP_TRIANGLES:
				var i := 0
				while i + 3 <= n:
					out.append([_corner(v, i), _corner(v, i + 2), _corner(v, i + 1)])
					i += 3
			OP_QUADS:
				var i := 0
				while i + 4 <= n:
					out.append([_corner(v, i), _corner(v, i + 2), _corner(v, i + 1)])
					out.append([_corner(v, i), _corner(v, i + 3), _corner(v, i + 2)])
					i += 4
			OP_STRIP:
				for i in n - 2:
					if i % 2 == 0:
						out.append([_corner(v, i), _corner(v, i + 2), _corner(v, i + 1)])
					else:
						out.append([_corner(v, i + 1), _corner(v, i + 2), _corner(v, i)])
	return out


## The primitive census the way the game's DBG_ROOM_WIRE_DISP counter sees a model: the header's
## nPoly per part counts primitives (a quad is one, a strip of n vertices is n-2), while the mesh
## expands every quad into two triangles. Both numbers are kept so ours and the game's can be
## compared in the same unit instead of triangles against polygons.
static func census(mesh: Dictionary) -> Dictionary:
	var c := {"n_poly": 0, "quads": 0, "tris": 0, "strips": 0, "strip_verts": 0, "tri_expanded": 0}
	for part in mesh.get("parts", []):
		c.n_poly = int(c.n_poly) + int(part.get("n_poly", 0))
		for prim in part.get("prims", []):
			@warning_ignore("integer_division")
			var n: int = (prim.verts as PackedInt32Array).size() / 4
			match int(prim.op):
				OP_TRIANGLES:
					@warning_ignore("integer_division")
					c.tris = int(c.tris) + n / 3
					@warning_ignore("integer_division")
					c.tri_expanded = int(c.tri_expanded) + n / 3
				OP_QUADS:
					@warning_ignore("integer_division")
					c.quads = int(c.quads) + n / 4
					@warning_ignore("integer_division")
					c.tri_expanded = int(c.tri_expanded) + (n / 4) * 2
				OP_STRIP:
					c.strips = int(c.strips) + 1
					c.strip_verts = int(c.strip_verts) + n
					c.tri_expanded = int(c.tri_expanded) + maxi(0, n - 2)
	return c


static func _corner(v: PackedInt32Array, i: int) -> Vector4i:
	# one key per distinct (pos, nrm, clr, tex) corner. Fixed-width fields do not fit here: obm1a00
	# addresses texcoord 7103, which overflows a 12-bit field and spills into the colour bits, and
	# the whole cabin came out smeared across its atlas because of it. A vector key has no width.
	return Vector4i(v[i * 4], v[i * 4 + 1], v[i * 4 + 2], v[i * 4 + 3])


static func position(mesh: Dictionary, i: int) -> Vector3:
	var s: float = MM / float(1 << int(mesh.shift))
	var v: PackedInt32Array = mesh.vtx
	return Vector3(v[i * 4], v[i * 4 + 1], v[i * 4 + 2]) * s


static func normal(mesh: Dictionary, i: int) -> Vector3:
	var s := (1.0 / 64.0) if mesh.nrm_s8 else (1.0 / 16384.0)
	var n: PackedInt32Array = mesh.nrm
	return (Vector3(n[i * 4], n[i * 4 + 1], n[i * 4 + 2]) * s).normalized()


## Surface arrays of one part: indexed vertices with deduplicated corners, plus the bone indices
## and weights of the vertices (bone = model part, as the weight palette lists them).
static func surface_arrays(mesh: Dictionary, part_index: int, bones: bool = false,
		rigid: int = -1) -> Dictionary:
	var part: Dictionary = mesh.parts[part_index]
	var seen := {}
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var bn := PackedInt32Array()
	var bw := PackedFloat32Array()
	var vids := PackedInt32Array()
	var tex: PackedInt32Array = mesh.tex
	var clr: PackedInt32Array = mesh.clr
	for tri in triangles(part):
		for corner in tri:
			var key: Vector4i = corner
			var at: int = seen.get(key, -1)
			if at < 0:
				at = verts.size()
				seen[key] = at
				var v: int = key.x
				var n: int = key.y
				var c: int = key.z
				var t: int = key.w
				verts.append(position(mesh, v))
				vids.append(v)
				norms.append(normal(mesh, n))
				if c < clr.size():
					var u: int = clr[c]
					cols.append(Color8((u >> 24) & 0xFF, (u >> 16) & 0xFF, (u >> 8) & 0xFF, u & 0xFF))
				else:
					cols.append(Color.WHITE)
				if t * 2 + 1 < tex.size():
					uvs.append(Vector2(tex[t * 2] / 256.0, tex[t * 2 + 1] / 256.0))
				else:
					uvs.append(Vector2.ZERO)
				if bones:
					if rigid >= 0:
						# an attachment model (Leon's hands) that the game hangs on one body part:
						# its own two parts are a rigid fist, so the wrist bone drives all of it
						bn.append(rigid); bn.append(0); bn.append(0); bn.append(0)
						bw.append(1.0); bw.append(0.0); bw.append(0.0); bw.append(0.0)
					else:
						var b := _skin(mesh, v)
						for k in 4:
							bn.append(b[0][k])
							bw.append(b[1][k])
			idx.append(at)
	@warning_ignore("integer_division")
	return {"vertices": verts, "normals": norms, "colors": cols, "uvs": uvs, "indices": idx,
			"vids": vids,
			"bones": bn, "weights": bw, "part": part_index, "tex_id": part.tex_id,
			"flags": part.flags, "alpha_tex": int(part.get("alpha_tex", -1)),
			"alpha_ref": int(part.get("alpha_ref", 0)),
			"triangles": idx.size() / 3}


## Four (bone, weight) slots of a vertex: MakeWeightPalette pairs, the last one taking the
## remainder so the weights add up to 1.
static func _skin(mesh: Dictionary, v: int) -> Array:
	var ids := PackedInt32Array([0, 0, 0, 0])
	var wts := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	var m: int = mesh.vtx[v * 4 + 3]
	if m >= 0 and m < mesh.weights.size():
		var w: Dictionary = mesh.weights[m]
		var total := 0.0
		for j in w.num:
			var rate: float = w.wht[j] * 0.01
			if j == w.num - 1:
				rate = 1.0 - total
			total += rate
			if j < 4:
				ids[j] = w.ids[j]
				wts[j] = rate
	return [ids, wts]


## Builds an ArrayMesh: one surface per part. opts: "bones" (bool), "materials" (Array of Material,
## indexed by part.tex_id) or "textures" (Array of Texture2D).
static func to_array_mesh(mesh: Dictionary, opts: Dictionary = {}) -> ArrayMesh:
	var out := ArrayMesh.new()
	var bones: bool = opts.get("bones", false)
	var mats: Array = opts.get("materials", [])
	var texs: Array = opts.get("textures", [])
	# the morph targets have to be registered on the mesh before the first surface, and every
	# surface then carries them all in the same order
	var shapes: Array = mesh.get("shapes", [])
	# blend shapes are correct data but render nothing on some drivers: the whole surface vanishes
	# as soon as one weight is not zero (checked with a one-shape mesh in this very build), so the
	# caller can switch them off and keep the geometry
	var n_shapes: int = 0 if not bool(opts.get("blend_shapes", true)) else mini(shapes.size(),
			int(opts.get("max_shapes", 64)))
	# The CPU path does not go through the engine's blend shapes at all, so it must not inherit
	# their switch: Re4Character turns use_blend_shapes off while use_cpu_morphs stays on, and a
	# shared counter wrote an empty target list into the mesh (the mouth never moved).
	var n_cpu: int = mini(shapes.size(), int(opts.get("max_shapes", 64)))
	# Godot defaults to NORMALIZED, where a target is a delta and the weights are renormalised
	# across all shapes. Our targets already hold the base position plus that shape's deltas
	# (RELATIVE), so the mesh has to say so or every multi-shape surface is dropped.
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	var cpu_morphs := bool(opts.get("cpu_morphs", false))
	var morph_list: Array = []
	if not cpu_morphs:
		for i in n_shapes:
			out.add_blend_shape("shape_%d" % i)
	for i in mesh.parts.size():
		var rigid_list: Array = opts.get("rigid", [])
		var rg: int = int(rigid_list[i]) if i < rigid_list.size() else -1
		var s := surface_arrays(mesh, i, bones, rg)
		if s.indices.size() == 0:
			continue
		# A part whose colour texture is opaque still cuts out correctly: its mask lives in the
		# separate `alpha_tex` (part + 0x0E), which material_for() bakes into the albedo alpha.
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = s.vertices
		arrays[Mesh.ARRAY_NORMAL] = s.normals
		# GX ignores the vertex colours of a material that does not use them, and the debug build
		# leaves zeros there (the hands are the visible case). With vertex_color_use_as_albedo that
		# paints the whole part black, so an all-zero set means "no modulation" and becomes white.
		if s.colors.size() > 0:
			var peak := 0.0
			var total := 0.0
			for c in s.colors:
				var lum := maxf(c.r, maxf(c.g, c.b))
				peak = maxf(peak, lum)
				total += lum
			var mean := total / float(s.colors.size())
			# Not every dead set is the all-zero one: r100 w093/w094/w095 come out at a mean of
			# 0.010 with 92% of the vertices under 0.05, which paints the whole 42.8 m surface
			# black while its specular still shows. The same answer applies: no modulation.
			if peak < 0.004 or mean < 0.05:
				var white := PackedColorArray()
				white.resize(s.colors.size())
				white.fill(Color(1, 1, 1, 1))
				s.colors = white
		arrays[Mesh.ARRAY_COLOR] = s.colors
		arrays[Mesh.ARRAY_TEX_UV] = s.uvs
		arrays[Mesh.ARRAY_INDEX] = s.indices
		if bones and s.bones.size() > 0:
			arrays[Mesh.ARRAY_BONES] = s.bones
			arrays[Mesh.ARRAY_WEIGHTS] = s.weights
		# blend shapes: Godot multiplies (target - base) by the weight, so each shape array holds
		# the base positions plus that shape's deltas, taken from the model's own shape table
		var blends: Array = []
		if not cpu_morphs and not shapes.is_empty() and s.vids.size() > 0:
			var by_v := {}
			for k in s.vids.size():
				var mv: int = s.vids[k]
				if by_v.has(mv):
					(by_v[mv] as Array).append(k)
				else:
					by_v[mv] = [k]
			for sh in shapes.slice(0, n_shapes):
				var bp: PackedVector3Array = s.vertices.duplicate()
				for e in sh:
					var dl: Vector3 = e[1]
					for k in (by_v.get(int(e[0]), []) as Array):
						bp[k] = s.vertices[k] + dl
				# Godot wants a target to carry *exactly* vertex and normal, with the same element
				# types as the base and nothing else: colour, uv, bones or weights in a target make
				# it reject the whole surface ("Blend shape format must match").
				var arr: Array = []
				arr.resize(Mesh.ARRAY_MAX)
				arr[Mesh.ARRAY_VERTEX] = bp
				arr[Mesh.ARRAY_NORMAL] = s.normals
				blends.append(arr)
		# CPU morphs: the renderer here drops a surface that carries more than one blend shape, so
		# the targets travel as plain data and Re4Morph.gd applies them per frame instead.
		if cpu_morphs:
			var entry: Dictionary = {}
			if n_cpu > 0 and s.vids.size() > 0:
				var by_v2: Dictionary = {}
				for k in s.vids.size():
					var mv2: int = s.vids[k]
					if by_v2.has(mv2):
						(by_v2[mv2] as Array).append(k)
					else:
						by_v2[mv2] = [k]
				var ds: Array = []
				for sh in shapes.slice(0, n_cpu):
					var d := PackedVector3Array()
					d.resize(s.vertices.size())
					for e in sh:
						for k2 in (by_v2.get(int(e[0]), []) as Array):
							d[k2] = e[1]
					ds.append(d)
				entry = {"base": s.vertices, "deltas": ds}
			morph_list.append(entry)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, blends)
		if cpu_morphs:
			out.set_meta("morph", morph_list)
		var mat: Material = null
		var stub_ids: Array = opts.get("stub_ids", [])
		if i < mats.size() and mats[i] != null:
			mat = mats[i]
		elif s.tex_id in stub_ids and bool(opts.get("skip_stub", false)):
			# probe only: drop the surface entirely to see if the ground stays closed without it
			continue
		elif s.tex_id in stub_ids:
			# the palette slot is the flat black filler: the game draws these parts blended, after the
			# scenery, with depth test but without depth write (docs UPDATE-M30.md), i.e. soft ground
			# shadows. An opaque black slab over the road is what they are not.
			# A filler slot is also what a part gets when its own texture is a gap, and such a part may
			# be a wall panel 7 m tall (`Block01/w022` is 13.4 x 7.3 x 11.5 m): drawn as a shadow card
			# it is the black wedge between the floor and the skirting the room shows. Only a surface
			# that lies flat on the floor can be a baked shadow; everything else keeps its geometry and
			# takes the substitute albedo with the room's own lighting.
			if _shadow_flat(s):
				var smask: Texture2D = null
				var si := int(s.tex_id) + 1
				if si < texs.size() and texs[si] != null and _alpha_varies(texs[si]):
					smask = texs[si]
				mat = material_shadow(int(opts.get("cull", CULL_BACK_MODE)), smask,
						(float(int(s.get("alpha_ref", 0))) + 1.0) / 255.0,
						opts.get("stub_tint", Color(0.0, 0.0, 0.0)))
			else:
				# Not a shadow: the filler slot also lands on the big shadow volumes that wrap the
				# room, and those span the whole frame. Leaving such a surface without a material is
				# not the same as drawing nothing — Godot then paints it with its default white
				# material, which is the bright slab over the floor. The game shows no geometry here,
				# so the surface gets a material that draws nothing at all.
				mat = material_invisible()
		elif s.tex_id >= 0 and s.tex_id < texs.size() and texs[s.tex_id] != null:
			var at: Texture2D = null
			var ai := int(s.get("alpha_tex", -1))
			if ai >= 0 and ai < texs.size():
				at = texs[ai]
			# A part that also names a specular sheet is the glass of a car window, and the game draws
			# it after the grime layer that shares its depth, so the tint lands on top of the dirt
			# instead of under it (r120: glass s26-s31/s48-s57 against grime s32-s47).
			var pri: int = 2 if int(s.get("spec_tex", 255)) != 255 else 1
			mat = material_for(texs[s.tex_id], s.flags, int(opts.get("cull", CULL_BACK_MODE)), at,
					opts.get("albedo", Color.WHITE), int(s.get("alpha_ref", 0)), pri)
			# The stubbed palette slots hold a flat black image, and that is the baked ground shadow of
			# UPDATE-M30.md: blended over the floor after the scenery, depth test, no depth write. Drawn
			# with the ordinary material it is an opaque slab and swallows half the room.
			if flat_black(texs[s.tex_id]):
				# The filler slot holds a flat black image. Rendering the part opaque black is what
				# makes the black sheet over the floor, and hiding it leaves a hole: the probe showed
				# the whole ground gone. The surface is real geometry, only its texture is empty, so it
				# keeps its shape and takes the substitute albedo with the room's own lighting.
				mat = material_untextured(s, int(opts.get("cull", CULL_BACK_MODE)), opts.get("albedo", Color.WHITE))
			elif _shadow_flat(s) and _alpha_soft(texs[s.tex_id]):
				# A soft shadow card carries a real texture, but most of it is transparent. Lying flat
				# on the floor and drawn with the ordinary material it is the black blob over the
				# square — the thing the probes were hiding by hand. The game blends these after the
				# scenery with no depth write, which is what material_shadow reproduces.
				mat = material_shadow(int(opts.get("cull", CULL_BACK_MODE)), texs[s.tex_id],
						(float(int(s.get("alpha_ref", 0))) + 1.0) / 255.0,
						opts.get("stub_tint", Color(0.0, 0.0, 0.0)))
		# A part without texture coordinates samples the texture at (0,0); when that slot holds the
		# palette filler the whole surface comes out black. GX draws such a part untextured and takes
		# its colour from the material/vertex colour, so bind no texture at all.
		if mat == null:
			mat = material_untextured(s, int(opts.get("cull", CULL_BACK_MODE)), opts.get("albedo", Color.WHITE))
		if mat != null:
			out.surface_set_material(out.get_surface_count() - 1, mat)
	return out


## The GX pipeline takes a part's cut-out from its own `alpha_tex` (part + 0x0E), not from the
## colour texture: Leon's hair cards use an opaque 64x128 tile of strands plus a second 64x128 mask
## whose alpha separates a strand from the hole between strands. StandardMaterial3D has a single
## texture slot, so the mask is baked into the colour texture's alpha channel.
static var _mask_cache := {}


static func alpha_masked(tex: Texture2D, alpha_tex: Texture2D) -> Texture2D:
	if tex == null or alpha_tex == null:
		return tex
	var key := "%d:%d" % [tex.get_instance_id(), alpha_tex.get_instance_id()]
	if _mask_cache.has(key):
		return _mask_cache[key]
	var base: Image = tex.get_image()
	var mask: Image = alpha_tex.get_image()
	if base == null or mask == null:
		return tex
	var use_alpha: bool = mask.detect_alpha() != Image.ALPHA_NONE
	base = base.duplicate()
	base.convert(Image.FORMAT_RGBA8)
	mask = mask.duplicate()
	mask.convert(Image.FORMAT_RGBA8)
	if mask.get_size() != base.get_size():
		mask.resize(base.get_width(), base.get_height(), Image.INTERPOLATE_BILINEAR)
	for y in base.get_height():
		for x in base.get_width():
			var mc := mask.get_pixel(x, y)
			var a: float = mc.a if use_alpha else (0.299 * mc.r + 0.587 * mc.g + 0.114 * mc.b)
			var c := base.get_pixel(x, y)
			c.a = c.a * a
			base.set_pixel(x, y, c)
	var out := ImageTexture.create_from_image(base)
	_mask_cache[key] = out
	return out


## A default material: the base texture, alpha clipping for the parts whose `flag` bit2 asks for an
## alpha texture (model.h:65), and the model's own cull mode, which is not double sided by default.
## Vertex colours carry the GX lighting, so the material itself is flat: no specular, no metal.
static func material_for(tex: Texture2D, part_flags: int = 0, cull_mode: int = CULL_BACK_MODE,
		alpha_tex: Texture2D = null, albedo: Color = Color.WHITE, alpha_ref: int = 0,
		priority: int = 1) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = alpha_masked(tex, alpha_tex) if alpha_tex != null else tex
	# scroll.h cSmxWork.MaterialColor -> cModelInfo::color: the object tints the texture, it does not
	# replace it, so it multiplies the albedo the same way the game multiplies the TEV colour.
	m.albedo_color = albedo
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.vertex_color_use_as_albedo = true
	# the GameCube pipeline lights these models with its own per-vertex colours and has no specular
	# term at all, so a glossy StandardMaterial3D turns every jacket and skin into plastic under
	# Godot's lights: matte, non-metallic, no specular unless a caller asks for it
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.metallic = 0.0
	m.metallic_specular = 0.0
	m.roughness = 1.0
	match cull_mode:
		CULL_FRONT_MODE:
			m.cull_mode = BaseMaterial3D.CULL_FRONT
		CULL_NONE_MODE:
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_:
			m.cull_mode = BaseMaterial3D.CULL_BACK
	# trans.cpp::alphaSetup runs wherever the part asks for it through its own reference, not only
	# where the header also names an alpha texture: a part with ref 0x40 and no mask was drawn fully
	# opaque, so its cut edges came out hard.
	# A flag that asks for a cut-out still has nothing to cut when the texture carries no transparent
	# texel at all: its alpha is then a veil over the surface, not a silhouette. Scissored at ref 0
	# it passes every pixel - which is what filled the r120 frame with solid slabs and hid the cabin
	# behind the car windows. Blended, it tints instead.
	var veil: bool = _alpha_tint(m.albedo_texture)
	var cut: bool = part_flags & 0x04 or alpha_tex != null or alpha_ref > 0
	# A part that carries its own alpha mask has a silhouette the game scissor-cuts and writes depth
	# for; `alpha_masked()` has already baked that mask into the albedo, so the soft edge is there and
	# the scissor keeps it. Blending such a part is what turned Leon's hair into flat sheets floating
	# over each other in r201s00: with no depth write, every card sorted against every other one and
	# the edges showed as ribbons. Only a cut-out that has no mask of its own - a card whose albedo
	# alpha is the drawing itself, like the lash card - blends.
	var soft_card: bool = cut and not veil and alpha_tex == null and _alpha_gradient(m.albedo_texture)
	if soft_card:
		# A cut-out painted with a soft brush: the lash card of ev0001 is 93 clear, 119 half
		# transparent and 44 solid texels out of 256 samples, so a scissor at ref 0 keeps every
		# half-transparent one and the silhouette comes out as stepped black combs.
		# GX runs the alpha test and the blend in one pass: pixels below ref are thrown away, the
		# rest blend and still write depth. Godot has no such mode, and the two extremes both
		# fail - a scissor keeps every soft texel solid (hair reads as slabs), a blend with depth
		# off sorts the cards by draw order (the fringe lies across the face). Blending with the
		# depth kept is the closest single pass, and it is what the hair needs.
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
		m.render_priority = priority
	elif cut and not veil:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		# trans.cpp::alphaSetup compares GREATER/ref, and at 8-bit alpha that is strictly alpha > ref,
		# so the cut keeps everything above ref/255. The old 0.5 was a guess and ate the soft parts
		# of every foliage card; ref 255 would discard even full alpha, so it falls back to the header
		# default of 0 (model.cpp: alpha_omit starts at 0xFF) rather than blanking the part.
		var ref: float = float(alpha_ref) / 255.0
		if alpha_ref >= 255:
			ref = 0.0
		# A part with its own mask has a silhouette the game cuts, and a blend cannot sort the
		# cards against each other: the outermost one takes the depth and everything behind it
		# blends into a smooth cap, which is the helmet the hair reads as. Cut at half the ramp
		# when the part asks for any ink at all: the disc's mask is 4-bit, here it is an 8-bit
		# bilinear ramp, and the literal 1/255 keeps every soft texel of it solid.
		m.alpha_scissor_threshold = clampf(0.5 if alpha_ref == 0 else ref + 1.0 / 255.0, 0.0, 1.0)
		# a cut-out has to write depth, else leaves and railings sort in front of each other
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	elif veil:
		# A texture whose alpha is one constant value below one is a veil, not a silhouette: there is
		# nothing to cut away and nothing fully opaque to keep. The game blends such a surface, and the
		# 16x8 tile at 0.60 here is a car window at 60% opacity. Left opaque it is the solid slab that
		# hid the whole cabin, and scissored at 0.5 it passed every pixel anyway.
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.render_priority = priority
		# The GameCube runs these coats through its TEV chain - texture x vertex colour, no ambient
		# term. Shaded by StandardMaterial3D, the ambient 0.65 and the directional light lift the
		# mottled 128x128 sheet from a dark grime into pale milk: mean rgb 98/103/106 against the
		# game's 72/69/62 on the same crop. Unshaded keeps the texture as the game leaves it.
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	elif _alpha_varies(tex):
		# A soft alpha ramp without a cut-out flag: the baked ground shadow of UPDATE-M30.md, a dark
		# blob on a transparent field. Opaque it is the black sheet over the floor - the alpha 0.29
		# is simply ignored. The original blends it over the scenery with depth test and no depth
		# write, so it tints the floor instead of replacing it.
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.render_priority = priority
	return m


## Total triangle count of a parsed model.
static func triangle_count(mesh: Dictionary) -> int:
	var n := 0
	for i in mesh.parts.size():
		n += triangles(mesh.parts[i]).size()
	return n

## Material for a part that carries no texture coordinates.
static var _flat_cache := {}


## True when every sampled texel of the image is black, i.e. the slot is the palette filler rather
## than art. Sampling 25 texels is enough: the filler is a single repeated 8-byte word, so the whole
## image is one colour, while real art never is.
static func flat_black(tex: Texture2D) -> bool:
	if tex == null:
		return false
	var id := tex.get_instance_id()
	if _flat_cache.has(id):
		return bool(_flat_cache[id])
	var img: Image = tex.get_image()
	var black := false
	if img != null:
		if img.is_compressed():
			img = img.duplicate()
			img.decompress()
		black = true
		@warning_ignore("integer_division")
		for y in [0, img.get_height() / 4, img.get_height() / 2, img.get_height() * 3 / 4, img.get_height() - 1]:
			@warning_ignore("integer_division")
			for x in [0, img.get_width() / 4, img.get_width() / 2, img.get_width() * 3 / 4, img.get_width() - 1]:
				var c: Color = img.get_pixel(x, y)
				if c.r > 0.02 or c.g > 0.02 or c.b > 0.02:
					black = false
					break
			if not black:
				break
	_flat_cache[id] = black
	return black


## The baked shadow: unshaded black, blended, and it never writes depth, exactly as the original
## draws its ET04 shadow surface.
## True when enough texels of the alpha channel sit strictly between clear and solid for a scissor
## to turn them into blocks: a hard-cut mask has almost none, a card painted with a soft brush has
## about a third of its texels that way.
static func _alpha_gradient(tex: Texture2D) -> bool:
	if tex == null:
		return false
	var key: int = tex.get_instance_id()
	if _grad_cache.has(key):
		return bool(_grad_cache[key])
	var img: Image = tex.get_image()
	var soft := false
	if img != null and img.get_width() > 1 and img.get_height() > 1:
		var n := 0
		var half := 0
		@warning_ignore("integer_division")
		var sx: int = maxi(1, img.get_width() / 32)
		@warning_ignore("integer_division")
		var sy: int = maxi(1, img.get_height() / 32)
		var y := 0
		while y < img.get_height():
			var x := 0
			while x < img.get_width():
				var a: float = img.get_pixel(x, y).a
				n += 1
				if a > 0.02 and a < 0.998:
					half += 1
				x += sx
			y += sy
		soft = n > 0 and float(half) / float(n) >= SOFT_ALPHA_BLEND
	_grad_cache[key] = soft
	return soft


## True when the mask actually carries a silhouette instead of a flat fill.
static func _alpha_varies(tex: Texture2D) -> bool:
	var key: int = tex.get_instance_id()
	if _vary_cache.has(key):
		return bool(_vary_cache[key])
	var img: Image = tex.get_image()
	var lo := 1.0
	var hi := 0.0
	if img != null and img.get_width() > 1 and img.get_height() > 1:
		@warning_ignore("integer_division")
		var sx: int = maxi(1, img.get_width() / 16)
		@warning_ignore("integer_division")
		var sy: int = maxi(1, img.get_height() / 16)
		var y := 0
		while y < img.get_height():
			var x := 0
			while x < img.get_width():
				var a: float = img.get_pixel(x, y).a
				lo = minf(lo, a)
				hi = maxf(hi, a)
				x += sx
			y += sy
	var v: bool = (hi - lo) > 0.02
	_vary_cache[key] = v
	return v


## True when the alpha of a texture is one flat veil: nothing fully transparent to cut away and
## nothing fully opaque to keep. Such a texture can never be a cut-out mask - a silhouette needs
## holes - and the constant value is the surface's own opacity, which the game blends. The six panes
## of the r120 car are exactly this: a 16x8 tile at 0.60 everywhere.
static var _tint_cache := {}


static func _alpha_tint(tex: Texture2D) -> bool:
	if tex == null:
		return false
	var key: int = tex.get_instance_id()
	if _tint_cache.has(key):
		return bool(_tint_cache[key])
	var tint := false
	var img: Image = tex.get_image()
	if img != null:
		# a TPL texture arrives VRAM compressed, and both detect_alpha and get_pixel want plain
		# RGBA8: on a compressed image detect_alpha answers ALPHA_NONE and every pane reads opaque
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		if img.detect_alpha() != Image.ALPHA_NONE:
			@warning_ignore("integer_division")
			var step: int = maxi(1, img.get_width() / 32)
			var lo := 1.0
			var hi := 0.0
			for y in range(0, img.get_height(), step):
				for x in range(0, img.get_width(), step):
					var a: float = img.get_pixel(x, y).a
					lo = minf(lo, a)
					hi = maxf(hi, a)
			tint = lo > 0.01 and hi < 0.99
	_tint_cache[key] = tint
	return tint


## A veil whose texels are bright. The r120 car carries two coats on the same pane: a dark tint
## (16x8, luma 0.22-0.32) and a light grime sheet (128x128, luma 0.55), each at 0.60. Blended one
## over the other they reach 1 - 0.4^2 = 0.84, and the bright sheet wins the tone: measured against
## the console frame the left third of that shot goes from 71 to 103, which is the milky window.
static var _luma_cache := {}


static func is_bright_veil(tex: Texture2D, alpha_tex: Texture2D = null) -> bool:
	if tex == null:
		return false
	var src: Texture2D = alpha_masked(tex, alpha_tex) if alpha_tex != null else tex
	if not _alpha_tint(src):
		return false
	var key: int = src.get_instance_id()
	if _luma_cache.has(key):
		return bool(_luma_cache[key])
	var bright := false
	var img: Image = src.get_image()
	if img != null:
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		@warning_ignore("integer_division")
		var step: int = maxi(1, img.get_width() / 32)
		var sum := 0.0
		var n := 0
		for y in range(0, img.get_height(), step):
			for x in range(0, img.get_width(), step):
				var c: Color = img.get_pixel(x, y)
				sum += c.r * 0.299 + c.g * 0.587 + c.b * 0.114
				n += 1
		bright = n > 0 and sum / n > 0.45
	_luma_cache[key] = bright
	return bright


## A material that keeps a surface in the mesh but draws nothing: dropping a part outright would
## shift every later surface index and with it the part-to-material and part-to-bone tables.
static func invisible_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0, 0, 0, 0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## True when a surface lies flat on the floor, i.e. it can be one of the baked ground shadows whose
## palette slot holds the black filler. `Block01/w022` points at a filler slot too and spans 7.3 m in
## height — a wall panel, not a shadow, and drawn as a shadow card it is the black wedge of the room.
## Height against footprint separates the two cleanly: the real cards of this room are 0.00 m tall.
## A shadow card's texture is a soft dark blob on a transparent field: it has real alpha and a large
## share of it sits under half. An opaque floor quad fails the second test, so the two never mix and
## a genuine floor is not turned into shade.
static var _soft_cache := {}


static func _alpha_soft(tex: Texture2D) -> bool:
	if tex == null:
		return false
	var id := tex.get_instance_id()
	if _soft_cache.has(id):
		return _soft_cache[id]
	var soft := false
	var img: Image = tex.get_image()
	if img != null and img.detect_alpha() != Image.ALPHA_NONE:
		img = img.duplicate()
		img.convert(Image.FORMAT_RGBA8)
		@warning_ignore("integer_division")
		var step: int = maxi(1, img.get_width() / 32)
		var low := 0
		var total := 0
		for y in range(0, img.get_height(), step):
			for x in range(0, img.get_width(), step):
				total += 1
				if img.get_pixel(x, y).a < 0.5:
					low += 1
		soft = total > 0 and float(low) / float(total) > 0.3
	_soft_cache[id] = soft
	return soft


static func _shadow_flat(s: Dictionary, max_span: float = 24.0) -> bool:
	var vs: PackedVector3Array = s.get("vertices", PackedVector3Array())
	if vs.size() < 3:
		return false
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for v in vs:
		lo = lo.min(v)
		hi = hi.max(v)
	var up: float = hi.y - lo.y
	var spread: float = maxf(hi.x - lo.x, hi.z - lo.z)
	# Flat is not enough: the baked shadow cards of this room are metres wide, while a terrain
	# slab of the same shape spans tens of metres. Capped, the eight black sheets of r100
	# (43.8 to 60.7 m) stop being read as shade, and w000 of r101 at 15.9 m keeps its card.
	if spread > max_span:
		return false
	return up <= 0.12 * maxf(spread, 0.0001)


## A material that draws nothing: a surface left without a material is painted by Godot with its
## default white material, and the shadow volumes of a room cover the whole frame with it.
static func material_invisible() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.0, 0.0, 0.0, 0.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func material_shadow(cull: int, mask: Texture2D = null, _thresh: float = 0.5, tint: Color = Color(0.0, 0.0, 0.0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if mask != null:
		# The filler slots come in pairs (9/10, 14/15, 16/17, 18/19): colour black, alpha mask next
		# door. The card is black where the mask is opaque and cut away everywhere else, which turns
		# the solid wedge into the tree silhouette the original shows.
		m.albedo_texture = mask
		# The mask of these slots has no opaque texel at all (half the texels are zero, the rest are
		# mids), so a scissor at any threshold turns the card into a solid black silhouette. Blended,
		# the same mask is the soft gradient it was drawn as, and SHADOW_ALPHA keeps it faint.
		m.albedo_color = Color(tint.r, tint.g, tint.b, SHADOW_ALPHA)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	else:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(tint.r, tint.g, tint.b, SHADOW_ALPHA)
	match cull:
		CULL_FRONT_MODE:
			m.cull_mode = BaseMaterial3D.CULL_FRONT
		CULL_NONE_MODE:
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_:
			m.cull_mode = BaseMaterial3D.CULL_BACK
	return m


static func material_untextured(_s: Dictionary, cull: int, albedo: Color, shadow: bool = true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	if cull == CULL_NONE_MODE:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	# UPDATE-M30.md: the original black ground surface is "separat nach der Raumkulisse, mit
	# Tiefenpruefung ohne Tiefenschreiben gezeichnet" — a soft blended shadow laid over the floor, not
	# an opaque slab. Drawn opaque with depth write it swallows half the room, which is exactly what
	# the big dark sheets did. Blended, no depth write, and a floor shadow reads as shade.
	if shadow:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(albedo.r, albedo.g, albedo.b, SHADOW_ALPHA)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
