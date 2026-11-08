extends SceneTree
## Does the game's own collision say r101 has walkable ground? The SAT file marks its polygons
## itself: the first `n_floor` are floors, the next `n_slope` slopes, the rest walls. This probe
## reads those groups straight from the bytes (no mesh, no meshbuilder) and measures each one,
## then rasterises the floors onto a 1 m grid to see how much of the room they cover.
const P = preload("res://re4/RE4BinaryParser.gd")
const RS = preload("res://re4/Re4Stage.gd")
const PATH := "/home/user/workspace/re4data/St1/r101.das"


func _initialize() -> void:
	var das: Dictionary = P.open_container(PATH)
	var data := PackedByteArray()
	for it in das.get("entries", []):
		if str(it.get("tag", "")) == "SAT" and int(it.get("size", 0)) > 0x40:
			data = it["data"]
			break
	print("S sat bytes=%d" % data.size())
	var starts: Array = []
	if (int(data[0]) & 0x80) != 0:
		for k in 16:
			if 4 + (k + 1) * 4 > data.size():
				break
			var o: int = RS._sat_u32(data, 4 + k * 4)
			if o == 0 or o + 0x14 > data.size():
				break
			starts.append(o)
	else:
		starts.append(0)
	print("S files=%d starts=%s" % [starts.size(), str(starts)])
	var tot := [0.0, 0.0, 0.0]
	var cnt := [0, 0, 0]
	var bmin := [Vector3.ONE * 1e9, Vector3.ONE * 1e9, Vector3.ONE * 1e9]
	var bmax := [-Vector3.ONE * 1e9, -Vector3.ONE * 1e9, -Vector3.ONE * 1e9]
	var ylo := 1e9
	var yhi := -1e9
	var cells := {}
	for si in starts.size():
		var base: int = int(starts[si])
		var n_vtx: int = RS._sat_u16(data, base + 0x02)
		var n_nrm: int = RS._sat_u16(data, base + 0x04)
		var n_edge: int = RS._sat_u16(data, base + 0x06)
		var n_poly: int = RS._sat_u16(data, base + 0x0A)
		var n_floor: int = RS._sat_u16(data, base + 0x0C)
		var n_slope: int = RS._sat_u16(data, base + 0x0E)
		print("S file%d vtx=%d nrm=%d edge=%d poly=%d floor=%d slope=%d wall=%d" % [si, n_vtx,
				n_nrm, n_edge, n_poly, n_floor, n_slope, n_poly - n_floor - n_slope])
		var p_vtx: int = base + 0x14
		var p_poly: int = p_vtx + (n_vtx + n_nrm + n_edge) * 12
		if n_vtx <= 0 or n_poly <= 0 or p_poly + n_poly * 0x14 > data.size():
			print("S file%d unreadable" % si)
			continue
		var verts := PackedVector3Array()
		verts.resize(n_vtx)
		for i in n_vtx:
			var o: int = p_vtx + i * 12
			verts[i] = Vector3(RS._sat_f32(data, o), RS._sat_f32(data, o + 4),
					RS._sat_f32(data, o + 8)) * 0.001
		for k in n_poly:
			var o2: int = p_poly + k * 0x14
			var a: int = RS._sat_u16(data, o2)
			var b: int = RS._sat_u16(data, o2 + 2)
			var c: int = RS._sat_u16(data, o2 + 4)
			if a >= n_vtx or b >= n_vtx or c >= n_vtx:
				continue
			var g := 2
			if k < n_floor:
				g = 0
			elif k < n_floor + n_slope:
				g = 1
			var pa: Vector3 = verts[a]
			var pb: Vector3 = verts[b]
			var pc: Vector3 = verts[c]
			tot[g] += (pb - pa).cross(pc - pa).length() * 0.5
			cnt[g] += 1
			for p in [pa, pb, pc]:
				bmin[g] = Vector3(minf(bmin[g].x, p.x), minf(bmin[g].y, p.y), minf(bmin[g].z, p.z))
				bmax[g] = Vector3(maxf(bmax[g].x, p.x), maxf(bmax[g].y, p.y), maxf(bmax[g].z, p.z))
			if g == 0:
				ylo = minf(ylo, minf(pa.y, minf(pb.y, pc.y)))
				yhi = maxf(yhi, maxf(pa.y, maxf(pb.y, pc.y)))
				var cen: Vector3 = (pa + pb + pc) / 3.0
				cells[Vector2i(int(floor(cen.x)), int(floor(cen.z)))] = true
	var names := ["floor", "slope", "wall"]
	for g in 3:
		print("S %s polys=%d area=%.0f m2 box=[%.1f..%.1f, %.1f..%.1f, %.1f..%.1f]" % [names[g],
				cnt[g], tot[g], bmin[g].x, bmax[g].x, bmin[g].y, bmax[g].y, bmin[g].z, bmax[g].z])
	print("S floor y %.2f .. %.2f  cells=%d of %d" % [ylo, yhi, cells.size(),
			int(ceil(40.163)) * int(ceil(43.613))])
	quit(0)
