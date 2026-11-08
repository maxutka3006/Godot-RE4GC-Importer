@tool
extends MeshInstance3D
## Morph (blend shape) targets applied on the CPU.
##
## This renderer drops a surface as soon as it carries more than one blend shape, and its
## `Mesh.surface_update_vertex_region` is a no-op (checked on a bare two-triangle mesh: the same
## call left the frame pixel-identical), so neither the engine's blend shapes nor a vertex-region
## upload can drive Leon's 29 face targets. This node keeps the targets as plain data and rebuilds
## the ArrayMesh whenever a weight changes: the attributes that never move (normals, colours, UVs,
## indices, bones, weights) are read back once, only the position array is recomputed.
##
## `deltas[k][i]` is the displacement of surface vertex `i` for shape `k`, straight out of the
## model's own shape table (cModelInfo + 0x2C, s16 units, already scaled to metres by MeshBuilder).

var weights := PackedFloat32Array()
var surfaces: Array = []

var _dirty := true
## how many times the mesh was rebuilt, for the visual probes
var applied := 0
## arrays and materials read from the original mesh once, so the rebuild only touches positions
var _arrays: Array = []
var _mats: Array = []

func setup(data: Array) -> void:
	surfaces = data
	var n := 0
	for s in surfaces:
		n = maxi(n, (s.get("deltas", []) as Array).size())
	weights.resize(n)
	weights.fill(0.0)
	_dirty = true
	# The script can be attached to a node that is already in the tree, so the engine may never
	# register this node's process callback on its own.
	set_process(true)

## The targets live in the mesh's metadata, not in this script: a saved .tscn keeps the resource
## meta but not a script variable, so a scene that is loaded (the movie renders exactly that way)
## starts with an empty target list and the face never moves. Restore it from the mesh.
func _ensure() -> void:
	if not surfaces.is_empty() or mesh == null:
		return
	var data: Array = mesh.get_meta("morph", [])
	if data.is_empty():
		return
	surfaces = data
	var n := 0
	for s in surfaces:
		n = maxi(n, (s.get("deltas", []) as Array).size())
	if weights.size() < n:
		weights.resize(n)
	set_process(true)
	_dirty = true

func _cache() -> void:
	if not _arrays.is_empty() or mesh == null:
		return
	for si in mesh.get_surface_count():
		_arrays.append(mesh.surface_get_arrays(si))
		_mats.append(mesh.surface_get_material(si))

func _w(i: int, v: float) -> void:
	if i >= weights.size():
		weights.resize(i + 1)
	if absf(weights[i] - v) > 0.00001:
		weights[i] = v
		_dirty = true

func _ready() -> void:
	_ensure()

func _process(_delta: float) -> void:
	_ensure()
	_cache()
	if not _dirty or mesh == null or _arrays.is_empty():
		return
	_dirty = false
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	for si in _arrays.size():
		var src: Array = _arrays[si]
		var arr: Array = src.duplicate()
		var base: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var v := base.duplicate()
		if si < surfaces.size():
			var s: Dictionary = surfaces[si]
			var b2: PackedVector3Array = s.get("base", PackedVector3Array())
			if b2.size() == v.size():
				v = b2.duplicate()
			var ds: Array = s.get("deltas", [])
			for k in mini(ds.size(), weights.size()):
				var w := weights[k]
				if absf(w) < 0.0005:
					continue
				var d: PackedVector3Array = ds[k]
				for i in mini(v.size(), d.size()):
					v[i] = v[i] + d[i] * w
		arr[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		if si < _mats.size() and _mats[si] != null:
			out.surface_set_material(out.get_surface_count() - 1, _mats[si])
	# keep the targets on the new resource as well: a rebuild must not make the node forget them
	if not out.has_meta("morph"):
		out.set_meta("morph", surfaces)
	mesh = out
	applied += 1

var w0 := 0.0:
	set(v):
		w0 = v
		_w(0, v)

var w1 := 0.0:
	set(v):
		w1 = v
		_w(1, v)

var w2 := 0.0:
	set(v):
		w2 = v
		_w(2, v)

var w3 := 0.0:
	set(v):
		w3 = v
		_w(3, v)

var w4 := 0.0:
	set(v):
		w4 = v
		_w(4, v)

var w5 := 0.0:
	set(v):
		w5 = v
		_w(5, v)

var w6 := 0.0:
	set(v):
		w6 = v
		_w(6, v)

var w7 := 0.0:
	set(v):
		w7 = v
		_w(7, v)

var w8 := 0.0:
	set(v):
		w8 = v
		_w(8, v)

var w9 := 0.0:
	set(v):
		w9 = v
		_w(9, v)

var w10 := 0.0:
	set(v):
		w10 = v
		_w(10, v)

var w11 := 0.0:
	set(v):
		w11 = v
		_w(11, v)

var w12 := 0.0:
	set(v):
		w12 = v
		_w(12, v)

var w13 := 0.0:
	set(v):
		w13 = v
		_w(13, v)

var w14 := 0.0:
	set(v):
		w14 = v
		_w(14, v)

var w15 := 0.0:
	set(v):
		w15 = v
		_w(15, v)

var w16 := 0.0:
	set(v):
		w16 = v
		_w(16, v)

var w17 := 0.0:
	set(v):
		w17 = v
		_w(17, v)

var w18 := 0.0:
	set(v):
		w18 = v
		_w(18, v)

var w19 := 0.0:
	set(v):
		w19 = v
		_w(19, v)

var w20 := 0.0:
	set(v):
		w20 = v
		_w(20, v)

var w21 := 0.0:
	set(v):
		w21 = v
		_w(21, v)

var w22 := 0.0:
	set(v):
		w22 = v
		_w(22, v)

var w23 := 0.0:
	set(v):
		w23 = v
		_w(23, v)

var w24 := 0.0:
	set(v):
		w24 = v
		_w(24, v)

var w25 := 0.0:
	set(v):
		w25 = v
		_w(25, v)

var w26 := 0.0:
	set(v):
		w26 = v
		_w(26, v)

var w27 := 0.0:
	set(v):
		w27 = v
		_w(27, v)

var w28 := 0.0:
	set(v):
		w28 = v
		_w(28, v)

var w29 := 0.0:
	set(v):
		w29 = v
		_w(29, v)

var w30 := 0.0:
	set(v):
		w30 = v
		_w(30, v)

var w31 := 0.0:
	set(v):
		w31 = v
		_w(31, v)
