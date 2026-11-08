@tool
class_name FcvMotion
extends RefCounted

## MotionData ("FCV"): a port of tools/motion/fcv.py and of the game's own evaluator
## (HermiteInterpolation + RotMatrix from game/math_sub.cpp), big-endian as on the GameCube.
##
## Layout (fcv.py, game/motion.cpp MotionSetCore):
##   u16 maxFrame (bits 14-15 flags) | u8 nJoints | u16 kind[n] | u8 partsNo[n] | pad to 4
##   u32 size | u32 keyOfs[n] | 3 axis blocks per joint (u16 count, u16 frame[count], key[count])
##
## A joint's kind says what the keys move: 1 = root position, 0x40 = root rotation, bit 2 = rotation,
## bit 4 = position, bit 8 = scale, bits 0x30 = IK chain (its `pos` keys are MODEL-space targets of
## the chain's end effector, not a local translation - see IKCave at the bottom of this file).

const ALIGN := 0x20

# fcc type -> [value fmt, tangent fmt]; fmt is 'f' f32, 'h' s16, 'b' s8 (h/b are value / 10000)
const FCC := {
	0: ["f", "f"], 1: ["f", "h"], 2: ["f", "b"],
	4: ["h", "f"], 5: ["h", "h"], 6: ["h", "b"],
	8: ["b", "f"], 9: ["b", "h"], 10: ["b", "b"],
	15: ["f", ""],
}
const FSIZE := {"f": 4, "h": 2, "b": 1}

var ok := false
var error := ""
var max_frame := 0
var frame_flags := 0
var n_frames := 1
var joints: Array = []          # [{kind, channel, fcc, parts, axes: [{frames, v, in, out}]}]
var is_camera := false          # joints laid out as cam_motion.cpp expects: pos, at, roll, fov
var is_empty := false


static func u8(d: PackedByteArray, o: int) -> int:
	return d[o]


static func u16(d: PackedByteArray, o: int) -> int:
	return (d[o] << 8) | d[o + 1]


static func u32(d: PackedByteArray, o: int) -> int:
	return (d[o] << 24) | (d[o + 1] << 16) | (d[o + 2] << 8) | d[o + 3]


static func f32(d: PackedByteArray, o: int) -> float:
	var b := PackedByteArray([d[o + 3], d[o + 2], d[o + 1], d[o]])
	return b.decode_float(0)


static func _s16(d: PackedByteArray, o: int) -> int:
	var v := (d[o] << 8) | d[o + 1]
	return v - 0x10000 if v >= 0x8000 else v


static func _s8(d: PackedByteArray, o: int) -> int:
	var v: int = d[o]
	return v - 0x100 if v >= 0x80 else v


static func _val(d: PackedByteArray, o: int, fmt: String) -> Array:
	if fmt == "f":
		return [f32(d, o), o + 4]
	if fmt == "h":
		return [float(_s16(d, o)) * 0.0001, o + 2]
	if fmt == "b":
		return [float(_s8(d, o)) * 0.0001, o + 1]
	return [0.0, o]


static func parse(d: PackedByteArray) -> FcvMotion:
	var m = load("res://re4/FcvMotion.gd").new()
	if d.size() < 8:
		m.error = "the file is shorter than 8 bytes"
		return m
	var raw := u16(d, 0)
	var n := u8(d, 2)
	m.max_frame = raw & 0x3FFF
	m.frame_flags = raw >> 14
	m.n_frames = m.max_frame + 1
	if n == 0:
		m.ok = true
		m.is_empty = true
		return m
	if 3 + 3 * n + 4 + 4 * n > d.size():
		m.error = "a header with %d joints does not fit in %d bytes" % [n, d.size()]
		return m
	var infos := PackedInt32Array()
	infos.resize(n)
	for i in range(n):
		infos[i] = u16(d, 3 + 2 * i)
	var parts_at := 3 + 2 * n
	var o := (3 + 3 * n + 3) & ~3
	o += 4                                            # the size word
	var ofs := PackedInt32Array()
	ofs.resize(n)
	for i in range(n):
		ofs[i] = u32(d, o + 4 * i)
	for i in range(n):
		var info: int = infos[i]
		var fcc: int = info >> 12
		if not FCC.has(fcc):
			m.error = "joint %d: key type %d is unknown" % [i, fcc]
			return m
		var j := {
			"kind": info & 0xFF,
			"channel": (info >> 8) & 0xF,
			"fcc": fcc,
			"parts": u8(d, parts_at + i),
			"axes": [],
		}
		var vs: String = FCC[fcc][0]
		var ts: String = FCC[fcc][1]
		var p: int = ofs[i]
		for a in range(3):
			if p + 2 > d.size():
				m.error = "joint %d: axis %d runs past the end of the file" % [i, a]
				return m
			var k := u16(d, p)
			p += 2
			if p + 2 * k > d.size():
				m.error = "joint %d: %d frames run past the end of the file" % [i, k]
				return m
			var frames := PackedInt32Array()
			frames.resize(k)
			for q in range(k):
				frames[q] = u16(d, p + 2 * q)
			p += 2 * k
			var vv := PackedFloat32Array()
			var ii := PackedFloat32Array()
			var oo := PackedFloat32Array()
			vv.resize(k)
			ii.resize(k)
			oo.resize(k)
			for q in range(k):
				var r: Array = _val(d, p, vs)
				vv[q] = r[0]
				p = r[1]
				if ts != "":
					r = _val(d, p, ts)
					ii[q] = r[0]
					p = r[1]
					r = _val(d, p, ts)
					oo[q] = r[0]
					p = r[1]
			j["axes"].append({"frames": frames, "v": vv, "in": ii, "out": oo})
		m.joints.append(j)
	m.ok = true
	m.is_camera = m._looks_like_camera()
	return m


## cam_motion.cpp reads joint 0 as the position, 1 as the look-at point, 2 as roll and 3 as fov,
## each a Vec of three axes (the scalars sit in .y).
func _looks_like_camera() -> bool:
	if joints.size() < 3 or joints.size() > 4:
		return false
	if not (joints[0].kind & 4) or not (joints[1].kind & 4):
		return false
	for i in range(2, joints.size()):
		if not (joints[i].kind & 2):
			return false
	return true


## HermiteInterpolation (game/math_sub.cpp) over one axis at `frame`.
func sample(joint: int, axis: int, frame: float) -> float:
	var ax: Dictionary = joints[joint].axes[axis]
	var fr: PackedInt32Array = ax.frames
	var n := fr.size()
	if n == 0:
		return 0.0
	if n == 1 or frame <= float(fr[0]):
		return ax.v[0]
	if frame >= float(fr[n - 1]):
		return ax.v[n - 1]
	for k in range(n - 1):
		var f0 := float(fr[k])
		var f1 := float(fr[k + 1])
		if frame >= f0 and frame <= f1:
			var t := 0.0 if f1 == f0 else (frame - f0) / (f1 - f0)
			return hermite(ax.v[k], ax.v[k + 1], ax.out[k], ax.in[k + 1], t)
	return ax.v[n - 1]


## f[(x0, x1, v0, v1)](t): x are the values, v the tangents (math_sub.cpp `hermite`).
static func hermite(x0: float, x1: float, v0: float, v1: float, t: float) -> float:
	var t2 := t * t
	var t3 := t * t2
	var h01 := -(t3 + t3) + 3.0 * t2
	var h11 := t3 - t2
	var h10 := h11 - t2 + t
	var h00 := -h01 + 1.0
	return x0 * h00 + x1 * h01 + v0 * h10 + v1 * h11


func sample_vec(joint: int, frame: float) -> Vector3:
	return Vector3(sample(joint, 0, frame), sample(joint, 1, frame), sample(joint, 2, frame))


## RotMatrix (low_RotMatrix in game/math_sub.cpp): m = Rz * Ry * Rx over the three angles.
## Building the basis from the game's own coefficients avoids guessing an Euler order.
static func rot_matrix(ang: Vector3) -> Basis:
	var sx := sin(ang.x)
	var cx := cos(ang.x)
	var sy := sin(ang.y)
	var cy := cos(ang.y)
	var sz := sin(ang.z)
	var cz := cos(ang.z)
	var m00 := cz * cy
	var m01 := cz * sx * sy - sz * cx
	var m02 := cz * cx * sy + sz * sx
	var m10 := sz * cy
	var m11 := sz * sx * sy + cz * cx
	var m12 := sz * cx * sy - cz * sx
	var m20 := -sy
	var m21 := cy * sx
	var m22 := cy * cx
	return Basis(Vector3(m00, m10, m20), Vector3(m01, m11, m21), Vector3(m02, m12, m22))


## Joints whose `pos` keys are IK targets rather than bone translations (fcv.py's warning:
## game/ik.cpp aims the chain at them, so applying them literally stretches the limbs).
func is_ik(joint: int) -> bool:
	return (int(joints[joint].kind) & 0x30) != 0


## The end effector of an IK chain: its `pos` keys are model-space targets (fcv.py's warning). In
## the shipped motions the chain root (kind & 0x30) sits two indices before the end effector.
func is_ik_target(joint: int) -> bool:
	for i in range(maxi(0, joint - 3), joint):
		if (int(joints[i].kind) & 0x30) != 0:
			return true
	return false


func target(joint: int) -> String:
	var kind: int = joints[joint].kind
	if kind == 1 or kind == 0x40:
		return "root"
	if kind & 2:
		return "rot"
	if kind & 4:
		return "pos"
	if kind & 8:
		return "scale"
	return ""
