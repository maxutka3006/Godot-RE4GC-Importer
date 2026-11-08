@tool
extends Node3D
## Leon's holster strap, solved the way the game solves it. The model has no motion for parts 29
## and 30 either: game/pl_cloth.cpp testHolsterSetLeon + testHolsterMoveLeon run a two-link
## pendulum over them (game/pendulum.cpp PenClothMove3) with gravity 25, damping 0.7, half
## parent-motion drag, four relaxation passes and a single collision sphere. The game arms it only
## for costume 1 (testHolsterSetLeon returns unless pl_costume == 1), so this node is opt-in: the
## r100s03 cutscene plays Leon in the jacket costume, where the strap is not simulated.

# leonHolsterP: 2 links on parts 29..30 (pl_cloth.cpp:80). The strap is a short chain with no
# side or chord links at all, so every entry of Up/Dp/Lp/Rp is 0xFF.
const CHAIN := [29, 30]
const PARENT := [-1, -1]
const CHILD := [-1, -1]
const SIDE := [-1, -1]
# leonHolsterMax: swing limit per link in radians (pl_cloth.cpp:85).
const MAXANG := [0.1, 0.1]

## leonHolsterAt (pl_cloth.cpp:88-90): one sphere on part 2, radius 90 mm, lifted 50 mm.
const AT_P1 := [2]
const AT_P2 := [2]
const AT_R := [90.0]
const AT_OFS := [Vector3(0, 50, 0)]

## testHolsterSetLeon, pl_cloth.cpp:439-469: Gravity 25, Rate 0.7, Move_rate 0.5,
## Bundle_num 4, Stretchy 1.0, Flag 0x100. PenClothSet is called with min_len 100 mm.
const GRAVITY := 25.0
const RATE := 0.7
const MOVE_RATE := 0.5
const STRETCHY := 1.0
const BUNDLE := 4
const MIN_LEN := 100.0
const MM := 0.001
const GAME_FPS := 29.97

## The chain is glued to the torso and the game only lets it swing a few degrees; with the full
## pull the tails still read as cloth, but the value is here so the look can be dialled without
## touching the formulas. 1.0 is the raw port of PenClothMove3.
@export var gravity_scale := 1.0

var skel: Skeleton3D
var links: Array = []
var root_prev := Vector3.ZERO
var primed := false


## Attach the solver to a character that carries the jacket chain, or return null.
static func attach(root: Node3D, skeleton: Skeleton3D) -> Node3D:
	if skeleton == null:
		return null
	if skeleton.get_bone_count() <= CHAIN[CHAIN.size() - 1]:
		return null
	for b in CHAIN:
		if not String(skeleton.get_bone_name(b)).begins_with("parts_"):
			return null
	var s: Script = load("res://re4/Re4Holster.gd")
	var n: Node3D = s.new()
	n.name = "HolsterPendulum"
	# the animation writes the bones first, the chain solves after it
	n.process_priority = 101
	root.add_child(n)
	n.set("skel", skeleton)
	n.prepare()
	return n


## Link lengths, chain axes and start points, all from the rest pose.
func prepare() -> void:
	if skel == null:
		return
	links.clear()
	for i in CHAIN.size():
		var b: int = CHAIN[i]
		var gb: Transform3D = skel.get_bone_global_rest(b)
		var e := {"bone": b, "len": MIN_LEN, "axis": Vector3.DOWN, "pos": gb.origin / MM,
				"old": gb.origin / MM, "speed": Vector3.ZERO, "side": 0.0}
		var c: int = CHILD[i]
		if c >= 0:
			var ofs: Vector3 = skel.get_bone_global_rest(CHAIN[c]).origin - gb.origin
			e["len"] = ofs.length() / MM
			e["axis"] = (gb.basis.inverse() * ofs).normalized()
		elif PARENT[i] >= 0:
			# PenClothSet: a link without a child borrows the parent's length and axis
			var p: Dictionary = links[PARENT[i]]
			e["len"] = p["len"]
			var up_basis: Basis = skel.get_bone_global_rest(CHAIN[PARENT[i]]).basis
			e["axis"] = (gb.basis.inverse() * up_basis * p["axis"]).normalized()
		links.append(e)
	# Length_l is half the distance between the two *simulated points* (PenClothSet measures it
	# after the chain has been built, and a point sits at its child joint, not at its bone
	# origin). They are filled in on the first solved frame, when those points exist.


func _ready() -> void:
	# a saved .tscn keeps the node and its script but not a plain object reference, so the skeleton
	# has to be picked up again from the tree
	if skel == null:
		var par: Node = get_parent()
		if par != null:
			skel = par.get_node_or_null("Skeleton3D") as Skeleton3D
	if skel != null and links.is_empty():
		prepare()


## Push a point out of one collision volume of leonJacketAt.
func _push_out(pt: Vector3, vol: int) -> Vector3:
	var b1: int = AT_P1[vol]
	var b2: int = AT_P2[vol]
	if b1 >= skel.get_bone_count() or b2 >= skel.get_bone_count():
		return pt
	var o1: Vector3 = skel.get_bone_global_pose(b1).origin / MM + (AT_OFS[vol] as Vector3)
	if b1 == b2:
		# sphere
		var dv: Vector3 = pt - o1
		var dl: float = dv.length()
		if dl > 0.0001 and dl < float(AT_R[vol]):
			return o1 + dv * (float(AT_R[vol]) / dl)
		return pt
	# capsule between the two parts
	var o2: Vector3 = skel.get_bone_global_pose(b2).origin / MM + (AT_OFS[vol] as Vector3)
	var seg: Vector3 = o2 - o1
	var seg_len2: float = seg.length_squared()
	var t: float = 0.0
	if seg_len2 > 0.0001:
		t = clampf((pt - o1).dot(seg) / seg_len2, 0.0, 1.0)
	var c: Vector3 = o1 + seg * t
	var dv2: Vector3 = pt - c
	var dl2: float = dv2.length()
	if dl2 > 0.0001 and dl2 < float(AT_R[vol]):
		return c + dv2 * (float(AT_R[vol]) / dl2)
	return pt


func _process(delta: float) -> void:
	if skel != null and links.is_empty():
		prepare()
	if skel == null or links.is_empty():
		return
	var step: float = clampf(delta * GAME_FPS, 0.01, 3.0)
	# the torso carries every root link, so one frame delta for the whole chain is enough
	var root_xf: Transform3D = skel.get_bone_global_pose(2)
	var first := not primed
	var motion := (root_xf.origin - root_prev) / MM
	if first:
		motion = Vector3.ZERO
	root_prev = root_xf.origin

	# The animated pose is read before the chain overwrites any of its bones: the solver adds a
	# swing on top of the animation, it does not replace it. Reading it later gave a reference
	# that was already rotated by the solver itself.
	var anim_g: Array = []
	var anim_r: Array = []
	for i in links.size():
		var b0: int = int(links[i]["bone"])
		anim_g.append(skel.get_bone_global_pose(b0).basis)
		anim_r.append(skel.get_bone_pose_rotation(b0))

	var pos: Array = []
	var gbs: Array = []
	var refs: Array = []
	var anchors: Array = []
	for i in links.size():
		var e: Dictionary = links[i]
		var b: int = int(e["bone"])
		var len_mm: float = float(e["len"])
		var p: int = int(PARENT[i])
		var ref: Basis
		var root_pt: Vector3
		if p < 0:
			# anchor: the joint this bone hangs from, where the animation puts it
			ref = anim_g[i]
			root_pt = skel.get_bone_global_pose(b).origin / MM
		else:
			var rest_ofs: Basis = skel.get_bone_global_rest(int(links[p]["bone"])).basis.inverse() * skel.get_bone_rest(b).basis
			ref = gbs[p] * rest_ofs * Basis(anim_r[i])
			root_pt = pos[p]
		var axis: Vector3 = e["axis"]
		var a_dir: Vector3 = (ref * axis).normalized()

		var pt: Vector3
		var speed: Vector3
		var old: Vector3
		if first:
			# PenClothSet builds the chain from the pose the model is already in
			pt = root_pt + a_dir * len_mm
			speed = Vector3.ZERO
			old = pt
			e["pos"] = pt
			e["old"] = pt
			e["speed"] = speed
			pos.append(pt)
			gbs.append(ref)
			refs.append(ref)
			anchors.append(root_pt)
			continue
		pt = e["pos"] as Vector3
		speed = e["speed"] as Vector3
		pt += motion * MOVE_RATE
		old = pt
		speed.y -= GRAVITY * gravity_scale * step
		pt += speed * step

		# PenClothMove3 pMax loop: the swing is measured against the direction the animation
		# asks for, and the game eases (ang*0.2 + max*0.8). The eased form cannot settle when
		# the point carries over between frames, so the limit is applied straight.
		if (pt - root_pt).length() < 0.0001:
			pt = root_pt + a_dir * len_mm
		var b_dir: Vector3 = (pt - root_pt).normalized()
		var ang: float = acos(clampf(a_dir.dot(b_dir), -1.0, 1.0))
		var lim: float = float(MAXANG[i])
		if ang > lim and ang < PI - 0.01:
			var cross := a_dir.cross(b_dir)
			if cross.length() > 0.000001:
				b_dir = a_dir.rotated(cross.normalized(), lim)
		pt = root_pt + b_dir * len_mm
		if not pt.is_finite():
			pt = root_pt + a_dir * len_mm
		speed = (pt - old) * RATE
		e["pos"] = pt
		e["old"] = old
		e["speed"] = speed
		pos.append(pt)
		refs.append(ref)
		anchors.append(root_pt)
		gbs.append(Basis(Quaternion(a_dir, b_dir)) * ref)

	if first:
		# PenClothSet: Length_l is half the rest distance between the two simulated points
		for i in links.size():
			var si: int = SIDE[i]
			if si >= 0 and i < pos.size() and si < pos.size():
				links[i]["side"] = (pos[i] as Vector3).distance_to(pos[si] as Vector3) * 0.5
		primed = true

	# the relaxation passes: side links, the chord to the parent, then the collision volumes
	for _k in BUNDLE:
		for i in links.size():
			var s: int = SIDE[i]
			if s >= 0:
				var dist: float = float(links[i]["side"])
				var v: Vector3 = (pos[s] as Vector3) - (pos[i] as Vector3)
				var d: float = v.length()
				if d > 0.0001:
					v = v * ((d * 0.5 - dist) * STRETCHY / d)
					pos[i] = (pos[i] as Vector3) + v
					pos[s] = (pos[s] as Vector3) - v
			var p: int = PARENT[i]
			if p >= 0:
				var v2: Vector3 = (pos[p] as Vector3) - (pos[i] as Vector3)
				var d2: float = v2.length()
				if d2 > 0.0001:
					var len_mm2: float = float(links[i]["len"])
					v2 = v2 * ((d2 - len_mm2) * 0.5 * STRETCHY / d2)
					pos[i] = (pos[i] as Vector3) + v2
					pos[p] = (pos[p] as Vector3) - v2
			var pt2: Vector3 = pos[i]
			for vol in AT_R.size():
				pt2 = _push_out(pt2, vol)
			if not pt2.is_finite():
				pt2 = anchors[i] + (refs[i] * (links[i]["axis"] as Vector3)).normalized() * float(links[i]["len"])
			pos[i] = pt2

	# final pass: keep every point at its link length and take the speed from the travel
	for i in links.size():
		var e2: Dictionary = links[i]
		var len3: float = float(e2["len"])
		var ref2: Basis = refs[i]
		var anchor: Vector3 = anchors[i]
		var v3: Vector3 = (pos[i] as Vector3) - anchor
		if v3.length() > 0.0001:
			var dir3: Vector3 = v3.normalized()
			var a3: Vector3 = (ref2 * (e2["axis"] as Vector3)).normalized()
			var ang3: float = acos(clampf(a3.dot(dir3), -1.0, 1.0))
			var lim3: float = float(MAXANG[i])
			if ang3 > lim3 and ang3 < PI - 0.01:
				var cr3 := a3.cross(dir3)
				if cr3.length() > 0.000001:
					dir3 = a3.rotated(cr3.normalized(), lim3)
			pos[i] = anchor + dir3 * len3
		var spd: Vector3 = ((pos[i] as Vector3) - (e2["old"] as Vector3)) * RATE
		e2["speed"] = spd
		e2["pos"] = pos[i]

		# the bone has to point where the solved point went, with its animated rotation kept:
		# the swing is applied in bone space and multiplied onto the pose the animation set
		var a2: Vector3 = (ref2 * (e2["axis"] as Vector3)).normalized()
		var b3: Vector3 = (pos[i] as Vector3) - anchor
		if b3.length() > 0.0001:
			var q2 := Quaternion(a2, b3.normalized())
			var loc2: Basis = Basis(anim_r[i]) * (ref2.inverse() * Basis(q2) * ref2)
			skel.set_bone_pose_rotation(int(e2["bone"]), loc2.get_rotation_quaternion())
