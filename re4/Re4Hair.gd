@tool
extends Node3D
## Leon's fringe, solved the way the game solves it. The event motion has no channels for the hair:
## the game simulates it every frame as a pendulum chain (game/pendulum.cpp PenClothMove) with the
## parameters of pl_cloth.cpp testHairSetLeon -- 21 links on parts 65..85, gravity 15, damping 0.75,
## 0.5 parent-motion rate, per-link swing limit and wind phase.
##
## The chain is NOT the grid cloth of game/cloth.cpp: that one (Cloth::calcSpeed / Cloth::move, the
## K_PARAM spring grid with T_PARAM integration) is the flag and banner cloth, and cModel hair never
## goes through it -- testHairSetLeon fills a CLOTH_INFO and calls PenClothSet / PenClothMove, which
## are the pendulum. What cloth.cpp contributes here is only its parameter names; the solver below
## follows pendulum.cpp line by line.

# leonHairP / leonHairUp / leonHairDp / leonHairMax / leonHairWindS / leonHairWindR, indices
# converted from parts numbers to link numbers (0xFF -> -1), pl_cloth.cpp:48-53.
const CHAIN := [65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85]
const UP := [-1, 0, 1, -1, 3, -1, 5, -1, 7, -1, 9, -1, 11, -1, 13, -1, 15, -1, 17, -1, 19]
const DOWN := [1, 2, -1, 4, -1, 6, -1, 8, -1, 10, -1, 12, -1, 14, -1, 16, -1, 18, -1, 20, -1]
const MAXANG := [0.4, 0.5, 0.6, 0.4, 0.5, 0.4, 0.5, 0.3, 0.3, 0.15, 0.15, 0.15, 0.15, 0.15, 0.15,
		0.3, 0.3, 0.4, 0.5, 0.4, 0.5]
const WINDS := [0.0, 0.0, 0.0, 1.0, 1.0, 1.5, 1.5, 2.0, 2.0, 2.5, 2.5, 3.0, 3.0, -2.5, -2.5,
		-2.0, -2.0, -1.5, -1.5, 0.0, 0.0]
const WINDR := [0.5, 1.0, 1.0, 0.5, 1.0, 0.5, 1.0, 0.5, 1.0, 0.5, 1.0, 0.5, 1.0, 0.5, 1.0, 0.5,
		1.0, 0.5, 1.0, 0.5, 1.0]

## leonHairAt (pl_cloth.cpp:54-59): four spheres on part 4 with no capsule offset -- the game
## always gives the chain At_num 4 of them. They are what keeps the fringe off the skull; without
## them gravity pulls the top links straight into the face.
const AT_PART := 4
const AT_R := [90.0, 85.0, 90.0, 75.0]
const AT_OFS := [Vector3(0, 90, 0), Vector3(0, 90, 50), Vector3(0, 100, 25), Vector3(0, 65, 50)]

## testHairSetLeon, pl_cloth.cpp:361-386: Gravity 15, Rate 0.75, Move_rate 0.5, Bundle_num 4,
## Stretchy 1.0, Flag 0x302 (no floor check, border collision on).
const GRAVITY := 15.0
const RATE := 0.75
const MOVE_RATE := 0.5
## pendulum.cpp:406 -- the distance constraints are relaxed Bundle_num times per frame.
const BUNDLE := 4
const MM := 0.001
## The game runs the sim once per 29.97 fps frame; the accumulator keeps that rate at any fps.
const GAME_FPS := 29.97
const MAX_STEPS := 3
## pendulum.cpp:16 GlobalWindAdd, added to WindSin with a random factor every frame (:269).
const GLOBAL_WIND_ADD := 1.0471976

## The raw PenClothMove pull. Swaying the chain with less than the game's gravity is no longer
## needed: the old solver projected every link onto its length once per frame instead of relaxing
## the distance constraints four times, so the chain was stiff and the full pull dropped the fringe
## over the eye. 1.0 is the game value.
@export var gravity_scale := 1.0

var skel: Skeleton3D
var bone_head := 64
var links: Array = []
var wind_sin := 0.0
var root_prev := Vector3.ZERO
var primed := false
var acc := 0.0


## Attach the solver to a character that carries the chain, or return null when it does not.
static func attach(root: Node3D, skeleton: Skeleton3D) -> Node3D:
	if skeleton == null:
		return null
	if skeleton.get_bone_count() <= CHAIN[CHAIN.size() - 1]:
		return null
	for i in range(CHAIN[0], CHAIN[CHAIN.size() - 1] + 1):
		if not String(skeleton.get_bone_name(i)).begins_with("parts_"):
			return null
	var s: Script = load("res://re4/Re4Hair.gd")
	var n: Node3D = s.new()
	n.name = "HairPendulum"
	# the animation writes the bones first, the chain solves after it
	n.process_priority = 100
	root.add_child(n)
	n.set("skel", skeleton)
	n.prepare()
	return n


## Link lengths, local chain axes and start points, all from the rest pose.
func prepare() -> void:
	if skel == null:
		return
	bone_head = skel.get_bone_parent(CHAIN[0])
	links.clear()
	for i in CHAIN.size():
		var b: int = CHAIN[i]
		var gb: Transform3D = skel.get_bone_global_rest(b)
		var e := {"bone": b, "len": 0.0, "axis": Vector3.DOWN, "pos": gb.origin / MM,
				"old": gb.origin / MM, "speed": Vector3.ZERO, "hit": 0}
		var d: int = DOWN[i]
		if d >= 0:
			var ofs: Vector3 = skel.get_bone_global_rest(CHAIN[d]).origin - gb.origin
			e["len"] = ofs.length() / MM
			e["axis"] = (gb.basis.inverse() * ofs).normalized()
		elif UP[i] >= 0:
			var p: Dictionary = links[UP[i]]
			e["len"] = p["len"]
			var up_basis: Basis = skel.get_bone_global_rest(CHAIN[UP[i]]).basis
			e["axis"] = (gb.basis.inverse() * up_basis * p["axis"]).normalized()
		# PenClothSet (pendulum.cpp:146-168) seeds a link's Pos on the CHILD bone and takes Length
		# as the bone-to-child distance: the pendulum point is the link's tail, and the bone is
		# rotated onto it (`pt - world` in the write-back below). Seeding it on the link's own bone
		# started every strand one link too high, so the fringe sat off the forehead.
		var tail: Vector3 = gb.origin
		if d >= 0:
			tail = skel.get_bone_global_rest(CHAIN[d]).origin
		else:
			tail = gb.origin + gb.basis * ((e["axis"] as Vector3) * float(e["len"]))
		e["pos"] = tail / MM
		e["old"] = tail / MM
		links.append(e)


func _ready() -> void:
	# a saved .tscn keeps the node and its script but not a plain object reference, so the skeleton
	# has to be picked up again from the tree: without this the solver silently does nothing after
	# a reload, which is how the render actually loads the scene
	if skel == null:
		var par: Node = get_parent()
		if par != null:
			skel = par.get_node_or_null("Skeleton3D") as Skeleton3D
	if skel != null and links.is_empty():
		prepare()


func _process(delta: float) -> void:
	if skel == null and links.is_empty():
		return
	if skel != null and links.is_empty():
		prepare()
	if skel == null or links.is_empty():
		return
	# The game advances the chain exactly once per 29.97 fps frame (pendulum.cpp runs from the frame
	# callback, there is no time argument), so the step is fixed and never scaled by delta. A slow
	# software render gives deltas of 0.2-1 s; accumulate them into whole game frames instead of
	# either freezing the chain or feeding it three frames of gravity at once.
	acc += delta * GAME_FPS
	var n: int = mini(int(floor(acc)), MAX_STEPS)
	acc -= float(n)
	if n <= 0:
		return
	# PenClothMove reads the drag from the model's root part, not from the head (`mpos = root->world`,
	# `a = root->world - root->world_old`, pendulum.cpp:281-283).
	var root_xf: Transform3D = skel.get_bone_global_pose(0)
	if not primed:
		# First tick: there is no previous root to take a delta from, and the animation has usually
		# already placed the character metres away from the rest pose while `prepare()` seeded the
		# links at the rest bones. Without this the chain starts ninety metres off the head and,
		# since the per-frame deltas are small, it never catches up.
		_snap()
		root_prev = root_xf.origin
		primed = true
		return
	var motion: Vector3 = (root_xf.origin - root_prev) / MM
	root_prev = root_xf.origin
	# A seek, a cut jump or a scene reload moves the root by metres in one tick; the game never sees
	# that, its root advances a millimetre or two per frame. Fed into the drag (Move_rate per step)
	# the jump throws the whole chain tens of metres away, and the distance constraints need about
	# twenty steps per metre to pull it back -- that is the fringe hanging over the eye for the
	# first second after a seek. A jump over 10 cm in one tick is a teleport, not a drag.
	if motion.length() > 100.0:
		_snap()
		return
	var per: Vector3 = motion / float(n)
	for s in n:
		_step(per)


## Teleport: the links start again from the pose the animation shows, with no leftover speed.
func _snap() -> void:
	acc = 0.0
	for e in links:
		var p: Vector3 = skel.get_bone_global_pose(int(e["bone"])).origin / MM
		e["pos"] = p
		e["old"] = p
		e["speed"] = Vector3.ZERO
		e["hit"] = 0


## One frame of PenClothMove (pendulum.cpp:225-533).
func _step(move: Vector3) -> void:
	var head_xf: Transform3D = skel.get_bone_global_pose(bone_head)
	var root_xf: Transform3D = skel.get_bone_global_pose(0)
	var mpos: Vector3 = root_xf.origin / MM
	var at_xf: Transform3D = skel.get_bone_global_pose(AT_PART)
	var at_o: Vector3 = at_xf.origin / MM
	# AT_OFS is in millimetres, as the chain is: the part's basis can carry the model's unit scale,
	# and with it the spheres land ninety metres over the head and never touch the fringe.
	var at_b: Basis = at_xf.basis.orthonormalized()

	# pendulum.cpp:284-293: the root speed is the horizontal part of the root motion, capped at 100
	# and scaled 0.05; the drag itself is the whole motion times Move_rate.
	var spd: float = minf(Vector2(move.x, move.z).length(), 100.0) * 0.05
	var a: Vector3 = move * MOVE_RATE
	# pendulum.cpp:269-271: WindSin walks by a random step of GlobalWindAdd every frame.
	wind_sin = wrapf(wind_sin + randf() * GLOBAL_WIND_ADD, -PI, PI)

	var pos: Array = []
	var world: Array = []
	var gbs: Array = []

	# pendulum.cpp:279-357: drag, gravity, wind, then the floor check (skipped: Flag 0x100).
	for i in links.size():
		var e: Dictionary = links[i]
		e["hit"] = 0
		var b: int = int(e["bone"])
		var p: int = int(UP[i])
		var base: Basis
		var root_pt: Vector3
		if p < 0:
			var rest: Transform3D = skel.get_bone_rest(b)
			base = head_xf.basis * rest.basis
			root_pt = (head_xf.origin + head_xf.basis * rest.origin) / MM
		else:
			base = gbs[p] * skel.get_bone_rest(b).basis
			root_pt = pos[p]
		gbs.append(base)
		world.append(root_pt)
		var pt: Vector3 = e["pos"]
		var speed: Vector3 = e["speed"]
		var old: Vector3 = pt
		# pendulum.cpp:279-357 integrates every link, the first one included: the game does not pin
		# a strand's root to its bone, it only keeps it inside the cone of `pMax` around the bone
		# direction (the swing-limit pass below), so a root that walks down that cone is the game's
		# own behaviour, not a defect
		pt += a
		old = pt
		speed.y -= GRAVITY * gravity_scale
		pt += speed
		# pendulum.cpp:305-341: the wind blows along the link's direction from the model root, its
		# direction scaled by the root speed and its phase and rate taken per link.
		if spd > 0.0:
			var v := Vector3(pt.x - mpos.x, 0.0, pt.z - mpos.z)
			if v.x != 0.0 and v.z != 0.0:
				v = v.normalized() * spd
				v *= (sin(wind_sin + float(WINDS[i])) + 1.0) * float(WINDR[i])
				pt += v
		e["pos"] = pt
		e["old"] = old
		e["speed"] = speed
		pos.append(pt)

	# pendulum.cpp:359-402: the swing limit against the link above. The angle is clamped and the
	# link is put on the cone at the current distance, before the distance constraints.
	for i in links.size():
		var e: Dictionary = links[i]
		var pt: Vector3 = e["pos"]
		var wp: Vector3 = world[i]
		var a_dir: Vector3 = (gbs[i] * (e["axis"] as Vector3)).normalized()
		var b_dir: Vector3 = pt - wp
		var d: float = b_dir.length()
		if d < 0.0001:
			b_dir = a_dir
			d = float(e["len"])
		else:
			b_dir /= d
		var ang: float = acos(clampf(a_dir.dot(b_dir), -1.0, 1.0))
		var lim: float = float(MAXANG[i])
		if ang > lim and ang < PI - 0.01:
			var cr: Vector3 = a_dir.cross(b_dir)
			if cr.length() > 0.000001:
				e["pos"] = wp + a_dir.rotated(cr.normalized(), ang * 0.2 + lim * 0.8) * d

	# pendulum.cpp:404-456: Bundle_num relaxation passes. Every pass moves the link and its parent
	# by half the length error each (the root link moves alone), then runs the collision, which is
	# what keeps the fringe out of the skull.
	for k in BUNDLE:
		for i in links.size():
			var e: Dictionary = links[i]
			var ln: float = float(e["len"])
			var p: int = int(UP[i])
			var pt: Vector3 = e["pos"]
			if p >= 0:
				var pp: Vector3 = pos[p]
				var v: Vector3 = pp - pt
				var d: float = v.length()
				if d > 0.0001:
					v *= 0.5 / d * (ln - d)
					pp += v
					pt -= v
				var hp: Array = _at_ck(pt, at_o, at_b)
				if hp[1]:
					e["hit"] = 1
				pt = hp[0]
				var hu: Array = _at_ck(pp, at_o, at_b)
				if hu[1]:
					(links[p] as Dictionary)["hit"] = 1
				pos[p] = hu[0]
			else:
				var v: Vector3 = world[i] - pt
				var d: float = v.length()
				if d > 0.0001:
					v *= 0.5 / d * (ln - d)
					pt -= v
				var hr: Array = _at_ck(pt, at_o, at_b)
				if hr[1]:
					e["hit"] = 1
				pt = hr[0]
			e["pos"] = pt
			pos[i] = pt

	# pendulum.cpp:458-514: the link is put back on its own radius, collided once more, its speed is
	# read from the movement of this frame and damped, and the bone is rotated onto it.
	for i in links.size():
		var e: Dictionary = links[i]
		var b: int = int(e["bone"])
		var ln: float = float(e["len"])
		var wp: Vector3 = world[i]
		var a_dir: Vector3 = (gbs[i] * (e["axis"] as Vector3)).normalized()
		var pt: Vector3 = e["pos"]
		var b_dir: Vector3 = pt - wp
		var d: float = b_dir.length()
		if d < 0.0001:
			b_dir = a_dir
		else:
			b_dir /= d
		pt = wp + b_dir * ln
		var hc: Array = _at_ck(pt, at_o, at_b)
		if hc[1]:
			e["hit"] = 1
		pt = hc[0]
		e["pos"] = pt
		pos[i] = pt
		# pendulum.cpp:485-494: Rate per link, cut to 30% on the frame the link touched a sphere.
		var speed: Vector3 = (pt - (e["old"] as Vector3)) * RATE
		if int(e["hit"]) == 1:
			speed *= 0.3
		e["speed"] = speed
		var q := Quaternion(a_dir, b_dir)
		var g_new: Basis = Basis(q) * gbs[i]
		var loc: Basis = (gbs[i] as Basis).inverse() * g_new
		skel.set_bone_pose_rotation(b, loc.get_rotation_quaternion())


## penClothAtCk: push the point out of the four head spheres, report whether it touched one.
func _at_ck(pt: Vector3, at_o: Vector3, at_b: Basis) -> Array:
	for k in AT_R.size():
		var c: Vector3 = at_o + at_b * (AT_OFS[k] as Vector3)
		var r_mm: float = float(AT_R[k])
		var dv: Vector3 = pt - c
		var dl: float = dv.length()
		if dl > 0.0001 and dl < r_mm:
			return [c + dv * (r_mm / dl), true]
	return [pt, false]
