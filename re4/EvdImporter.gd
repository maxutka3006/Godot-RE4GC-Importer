@tool
class_name EvdImporter
extends RefCounted

## Turns an event file (.evd) into a Godot AnimationPlayer, following what the game itself does
## (src/game/event.cpp + src/game/cam_motion.cpp):
##
##  * Event::ExePacket_Cam (packet 6) starts a cut: the packet names a camera motion bin, and the
##    cut lasts the motion's frame count (`CalMaxFrame`: u16 maxFrame + 1).
##  * Event::ExePacket_CamDammy (packet 8) is a cut with no camera data, its length is `val.no`.
##  * The event's timeline is the cuts in packet order (Event::CalMaxCut counts them the same way).
##  * CameraMotion::move() evaluates four joints: 0 = position, 1 = look-at point, 2 = roll,
##    fov = joint 3 (radians, degrees on output), each a Vec whose scalars sit in .y.
##
## Positions are millimetres (StageLoader's floor values are mm too), so `unit_scale` turns them
## into metres; 1 Godot unit = 1 m by default.

const Parser := preload("res://re4/RE4BinaryParser.gd")
const Fcv := preload("res://re4/FcvMotion.gd")
const MB := preload("res://re4/MeshBuilder.gd")
const TP := preload("res://re4/TplTexture.gd")
const RC := preload("res://re4/Re4Character.gd")
const EXT := preload("res://re4/ExternalBins.gd")
const FLT := preload("res://re4/Re4Filter.gd")

const CUT_CAM := 6
const CUT_DAMMY := 8
const PAC_END := 27
const SET_OM := 3
const SET_PARTS := 4
const SET_POS := 9
const SET_MOT := 11
const SET_SHP := 12
## Packet 0x0e: the light environment a cut runs with (`event/<room>/<evt>/etc/<evt>_NNN.lit`).
## One per cut in r100s03, named by the cut index, and it is where the depth of field lives.
const SET_LIT := 14

var fps := 29.97           # EVT_FRAME_RATE (game/event.cpp:135): a cut's timeline is 29.97 fps
var unit_scale := 0.001    # mm -> m
var fov_gc := false        # Console framing: the game projects at 4:3 (`camera.cpp:98`) with Fovy as
                           # the vertical angle (`cam_motion.cpp:95`) and then paints the cinesco bars,
                           # rows 0..56 and 393..449 of 448 (`cinesco.cpp:78`) — the picture is a 4:3
                           # frame cut to 337 rows, which is exactly 16:9 (0.75 * 4/3), so a 16:9
                           # screen needs no bars at all: the same picture comes out `CINESCO` of the
                           # angle. `fov_wide` keeps the width instead (not exposed in the dialog)
var fov_wide := false
const CINESCO := 337.0 / 448.0   # the console's visible band: rows 56..393 of 448 (`cinesco.cpp:78`)
var errors: Array = []
var warnings: Array = []


# ---------------------------------------------------------------- packets and cuts

static func s16(d: PackedByteArray, o: int) -> int:
	var v := (d[o] << 8) | d[o + 1]
	return v - 0x10000 if v >= 0x8000 else v


## Walks the packet stream of an event block. EvtPacket (include/event.h):
## id (i32) | flag (u32) | cut (s16) | frame (s16) | size (s16) | pad | union { ... }
static func read_packets(d: PackedByteArray) -> Dictionary:
	if d.size() < 0x50 or d.slice(0, 5).get_string_from_ascii() != "event":
		return {"ok": false, "error": "evd: no 'event' header"}
	var pac_ofs: int = Parser.be_u32(d, 0x40)
	if pac_ofs < 0x50 or pac_ofs >= d.size():
		return {"ok": false, "error": "evd: packet offset %x out of %x" % [pac_ofs, d.size()]}
	var out: Array = []
	var o: int = pac_ofs
	while true:
		if o + 0x10 > d.size():
			return {"ok": false, "error": "evd: packet at %x runs past the end" % o}
		var id: int = Parser.be_s32(d, o)
		var flag: int = Parser.be_u32(d, o + 4)
		var cut: int = s16(d, o + 8)
		var frame: int = s16(d, o + 0x0A)
		var size: int = s16(d, o + 0x0C)
		if id < 0 or id >= 33:
			return {"ok": false, "error": "evd: packet id %d at %x is not an EvtTp" % [id, o]}
		var pk := {"id": id, "flag": flag, "cut": cut, "frame": frame, "offset": o, "size": size}
		if id == CUT_CAM:
			pk["name"] = Parser._ascii_z(d, o + 0x10, 0x0C) + Parser._ascii_z(d, o + 0x1C, 0x30)
		elif id == SET_LIT:
			# the same union as a model packet: a 12-byte head and a 0x30-byte bin path, split
			# across the 0x10 boundary
			pk["name"] = Parser._ascii_z(d, o + 0x10, 0x0C) + Parser._ascii_z(d, o + 0x1C, 0x30)
		elif id == CUT_DAMMY:
			pk["frames"] = (d[o + 0x10] << 8) | d[o + 0x11]
		out.append(pk)
		if id == PAC_END or size <= 0:
			break
		o += size
	return {"ok": true, "packets": out, "start": pac_ofs}


## The cuts in packet order, each with its camera motion resolved out of the event's bins.
func read_cuts(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "no such file: " + path}
	var d := FileAccess.get_file_as_bytes(path)
	var ev: Dictionary = Parser.parse_event(d)
	if not ev.ok:
		return ev
	var bins := {}
	for it in ev.items:
		bins[it.label] = it.data
	var stream: Dictionary = read_packets(d)
	if not stream.ok:
		return stream
	var cuts: Array = []
	# packet 0x0e names the light environment of the cut in its own `cut` field
	var lit_of_cut := {}
	for pk in stream.packets:
		if pk.id == SET_LIT and int(pk.cut) >= 0:
			lit_of_cut[int(pk.cut)] = String(pk.get("name", ""))
	for pk in stream.packets:
		if pk.id == CUT_CAM:
			var bin_name: String = pk.name
			if not bins.has(bin_name):
				errors.append("packet @%x: bin '%s' is not in the table" % [pk.offset, bin_name])
				continue
			var m = Fcv.parse(bins[bin_name])
			if not m.ok:
				errors.append("%s: %s" % [bin_name, m.error])
				continue
			if not m.is_camera:
				warnings.append("%s: does not look like a camera track (%d joints)" % [bin_name, m.joints.size()])
			cuts.append({"kind": "cam", "name": bin_name.get_file(), "bin": bin_name,
					"motion": m, "frames": m.max_frame + 1})
		elif pk.id == CUT_DAMMY:
			cuts.append({"kind": "dammy", "name": "camdammy", "bin": "", "motion": null,
					"frames": int(pk.frames)})
	var total := 0
	for c in cuts:
		c["start"] = total
		total += int(c.frames)
	for i in cuts.size():
		cuts[i]["lit"] = String(lit_of_cut.get(i, ""))
	return {"ok": true, "cuts": cuts, "total_frames": total, "bins": bins,
			"packets": stream.packets.size(), "path": path}


# ---------------------------------------------------------------- camera animation

## Joint index of a camera motion by role (cam_motion.cpp reads 0 position, 1 look-at, 2 roll,
## 3 fov), or -1 when the motion does not carry that joint.
func _cam_joint(m, idx: int) -> int:
	# cam_motion.cpp: CameraMotion::move() switches on pJoint_no[i] (a joint's parts
	# number), so the roles follow those numbers and not the order the joints happen to
	# sit in the file: a cut that ships pos, at and fov without roll keeps parts 0, 1 and
	# 3, and index 2 is its fov, not a roll.
	if m == null:
		return -1
	for i in m.joints.size():
		if int(m.joints[i].get("parts", -1)) == idx:
			return i
	return -1


## One frame of a camera motion: {t, pos, at, basis, roll, fov}. The basis looks from the position
## to the look-at point and then rolls around the view axis, which is what CameraMotion::move()
## produces. A look-at point sitting on top of the position (or straight above it) would leave the
## basis undefined, so `up` falls back to -Z there instead of letting looking_at pick a random one.
func _cam_pose(m, f: int, t: float) -> Dictionary:
	var j_pos := _cam_joint(m, 0)
	var j_at := _cam_joint(m, 1)
	var pos: Vector3 = m.sample_vec(j_pos, float(f)) * unit_scale if j_pos >= 0 else Vector3.ZERO
	var at: Vector3 = m.sample_vec(j_at, float(f)) * unit_scale if j_at >= 0 else pos - Vector3.FORWARD
	var dir := at - pos
	var basis := Basis.IDENTITY
	if dir.length() > 0.000001:
		var d := dir.normalized()
		var up := Vector3.BACK if absf(d.dot(Vector3.UP)) > 0.999 else Vector3.UP
		basis = Basis.looking_at(d, up)
	var j_roll := _cam_joint(m, 2)
	var roll: float = float(m.sample(j_roll, 1, float(f))) if j_roll >= 0 else 0.0
	if roll != 0.0:
		basis = basis.rotated(basis.z, roll)
	var j_fov := _cam_joint(m, 3)
	var fov: float = rad_to_deg(float(m.sample(j_fov, 1, float(f)))) if j_fov >= 0 else 60.0
	return {"t": t, "pos": pos, "at": at, "basis": basis, "roll": roll, "fov": fov}


## One Animation for one camera motion: position, quaternion and fov, baked per frame through the
## game's own hermite evaluator (so no interpolation surprises: the game samples per frame too).
func camera_animation(m, _anim_name: String, t0: float = 0.0) -> Animation:
	var a := Animation.new()
	a.length = t0 + float(m.max_frame) / fps if m.max_frame > 0 else t0
	a.loop_mode = Animation.LOOP_NONE
	var t_pos := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t_pos, ^"Camera3D:position")
	a.track_set_interpolation_type(t_pos, Animation.INTERPOLATION_LINEAR)
	var t_rot := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t_rot, ^"Camera3D:quaternion")
	a.track_set_interpolation_type(t_rot, Animation.INTERPOLATION_LINEAR)
	var j_fov := _cam_joint(m, 3)
	var t_fov := -1
	if j_fov >= 0:
		t_fov = a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(t_fov, ^"Camera3D:fov")
		a.track_set_interpolation_type(t_fov, Animation.INTERPOLATION_LINEAR)
	for f in range(m.max_frame + 1):
		var pose: Dictionary = _cam_pose(m, f, t0 + float(f) / fps)
		a.track_insert_key(t_pos, pose.t, pose.pos)
		a.track_insert_key(t_rot, pose.t, (pose.basis as Basis).get_rotation_quaternion())
		if t_fov >= 0:
			a.track_insert_key(t_fov, pose.t, _fov_out(pose.fov))
	_restore_step(a)
	return a


## Godot's default new tracks use UPDATE_CONTINUOUS and LINEAR already; this only pins the step of
## value tracks that would otherwise round to the project's precision setting.
func _restore_step(a: Animation) -> void:
	for i in a.get_track_count():
		if a.track_get_type(i) == Animation.TYPE_VALUE:
			a.value_track_set_update_mode(i, Animation.UPDATE_CONTINUOUS)


## The angle the camera gets. Plain, the game's Fovy is the vertical angle of a 4:3 frame, so on a
## 16:9 camera it widens the view sideways. With `fov_gc` the camera keeps the height and the angle
## shrinks to the cinesco band — `CINESCO` of the projection plane (`cinesco.cpp:78`), so the visible
## picture is the console's and its horizontal angle comes out the game's own. `fov_wide` turns the
## value into the 4:3 horizontal angle instead, for a camera that keeps its width.
func _fov_out(v: float) -> float:
	if not fov_gc:
		return v
	var t := tan(deg_to_rad(v) * 0.5)
	if fov_wide:
		return rad_to_deg(2.0 * atan(t * (4.0 / 3.0)))
	return rad_to_deg(2.0 * atan(t * CINESCO))


## The whole event as one Animation: the cuts laid back to back, in the order the packets start
## them, with a marker per cut so you can see the seams in the editor.
## Off means the tracks interpolate straight from the last key of one cut to the first key of the
## next, which is what a timeline with holes does by itself.
var hold_cuts := true


func cut_animation(ev: Dictionary, chars: Array = [], filters: Array = []) -> Animation:
	var a := Animation.new()
	var total: int = ev.total_frames
	a.length = float(total) / fps
	a.loop_mode = Animation.LOOP_NONE
	# one method key per cut hands the camera that cut's CameraAttributes (depth of field)
	var t_attr := -1
	if not filters.is_empty():
		t_attr = a.add_track(Animation.TYPE_METHOD)
		a.track_set_path(t_attr, ^"Camera3D")
	var t_pos := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t_pos, ^"Camera3D:position")
	a.track_set_interpolation_type(t_pos, Animation.INTERPOLATION_LINEAR)
	var t_rot := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(t_rot, ^"Camera3D:quaternion")
	a.track_set_interpolation_type(t_rot, Animation.INTERPOLATION_LINEAR)
	var t_fov := -1
	for c in ev.cuts:
		if c.motion != null and _cam_joint(c.motion, 3) >= 0:
			t_fov = a.add_track(Animation.TYPE_VALUE)
			a.track_set_path(t_fov, ^"Camera3D:fov")
			a.track_set_interpolation_type(t_fov, Animation.INTERPOLATION_LINEAR)
			break
	var tracks: Dictionary = _new_tracks(chars)
	var ci := 0
	for c in ev.cuts:
		var t0: float = float(c.start) / fps
		if t_attr >= 0 and ci < filters.size() and filters[ci] != null:
			a.track_insert_key(t_attr, t0, {"method": &"set_attributes", "args": [filters[ci]]})
		a.add_marker("cut%02d_%s" % [c.start, String(c.name).get_basename()], t0)
		var m = c.motion
		if m != null:
			for f in range(m.max_frame + 1):
				var pose: Dictionary = _cam_pose(m, f, t0 + float(f) / fps)
				a.track_insert_key(t_pos, pose.t, pose.pos)
				a.track_insert_key(t_rot, pose.t, (pose.basis as Basis).get_rotation_quaternion())
				if t_fov >= 0:
					a.track_insert_key(t_fov, pose.t, _fov_out(pose.fov))
		for ch in chars:
			var tk: Dictionary = tracks[String(ch["name"])]
			_put_cut_motion(a, ch, tk, ci, int(c.start), int(c.frames), 0.0)
			_put_cut_shape(a, ch, tk, ci, int(c.start), int(c.frames), 0.0)
		ci += 1
	if hold_cuts:
		var seams: Array = []
		for c in ev.cuts:
			if int(c.start) > 0:
				seams.append(float(c.start) / fps)
		_hold_gaps(a, seams)
	_hide_before_first_key(a, tracks)
	return a


## Cuts do not touch: the last key of one cut and the first key of the next sit one frame apart, and
## the timeline draws a straight line through that frame — r120s00 cut 0 ends with the car at x = +30
## and cut 1 opens at x = -87, so the frame between them shows a pose the game never draws. A key a
## hair before each seam, carrying the previous cut's last sample, holds the pose up to the cut and
## leaves the jump inside the seam itself, where the game switches shot outright. `seams` is the
## event time of every cut after the first.
func _hold_gaps(a: Animation, seams: Array) -> void:
	if seams.is_empty():
		return
	# 2 ms, not a hair: a key 0.1 ms before the next one is close enough for Godot to merge the two,
	# and the merge eats the new cut's first key instead of the hold (the car then slides from the old
	# shot straight into the second frame of the new one). 2 ms is a twelfth of a frame at 60 fps.
	var eps := 0.002
	for tk in a.get_track_count():
		# the model's own place is a typed track (TYPE_POSITION_3D), the camera and the bones are
		# plain value tracks: both carry a Vector3 key, so the hold applies to either
		var ty: int = a.track_get_type(tk)
		if ty != Animation.TYPE_VALUE and ty != Animation.TYPE_POSITION_3D \
				and ty != Animation.TYPE_ROTATION_3D and ty != Animation.TYPE_SCALE_3D:
			continue
		var n: int = a.track_get_key_count(tk)
		if n < 2:
			continue
		var holds: Array = []
		var k := 0
		var has_prev := false
		var prev_v = null
		for s in seams:
			var ts := float(s)
			while k < n and a.track_get_key_time(tk, k) < ts:
				prev_v = a.track_get_key_value(tk, k)
				has_prev = true
				k += 1
			if not has_prev or k >= n:
				continue          # the track ends inside this cut: _hold_tracks owns that case
			var t_prev: float = a.track_get_key_time(tk, k - 1)
			if ts - t_prev <= eps:
				continue
			holds.append([ts - eps, prev_v])
		for h in holds:
			a.track_insert_key(tk, float(h[0]), h[1])


## Track bookkeeping per character, so every cut of the event adds keys to the same tracks.
func _new_tracks(chars: Array) -> Dictionary:
	var t := {}
	for ch in chars:
		t[String(ch["name"])] = {"rot": {}, "pos": {}, "root": {}, "vis": -1}
	return t


## Freezes a character's pose tracks at the given times by repeating their last sample. The game
## stops driving a model when a cut has no packet for it, and a motion that is shorter than its cut
## simply ends: in both cases the model keeps the pose it had, it never interpolates ahead.
func _hold_tracks(a: Animation, tkd: Dictionary, times: Array) -> void:
	for key in ["pos", "rot"]:
		var dict: Dictionary = tkd.get(key, {})
		for part in dict:
			var tk: int = int(dict[part])
			var kn: int = a.track_get_key_count(tk)
			if kn == 0:
				continue
			var v = a.track_get_key_value(tk, kn - 1)
			for t in times:
				a.track_insert_key(tk, float(t), v)


## One cut of one character. The event opens a cut by clearing every model motion and then starts
## the cut's own Mot packet (event.cpp: ExePacket_Cam -> MotClear, then ExePacket_Mot), so the
## character plays `cut N`'s .fcv from its first frame here and is *hidden* when the cut has no
## packet for it (Event::ControlTransFlag hides a model whose motion is not set).
## `t_base` is the event time the animation counts from: 0 for the whole event, the cut's start
## for a single-cut animation.
func _put_cut_motion(a: Animation, ch: Dictionary, tk: Dictionary, ci: int, g0: int, gframes: int,
		t_base: float) -> int:
	var rel_base: float = float(g0) / fps - t_base
	var t_cut: float = rel_base
	var mots: Array = ch.get("mots", [])
	var attached := int(ch.get("attach_part", -1)) >= 0
	# The player's gear rides on the skeleton as its own models: obm3000a-f sit on attach parts
	# 11-17 and are the holster, the knife and the handgun. The game owns them through cPlWep
	# (pl_wep.cpp: weaponLoad/weaponRelease), and a player without a weapon shows none of them —
	# every cut of r120s00 rendered Leon holding a pistol the scene does not give him.
	# No cut callback turns these on: they stay off for the whole event, not per cut.
	if String(ch.get("node", "")).get_file().begins_with("obm3000"):
		_vis_key(a, ch, tk, t_cut, false)
		return 0
	if attached:
		var rule: Array = CUT_CALLBACK_VISIBLE.get(String(ch.get("name", "")), [])
		if not rule.is_empty():
			_vis_key(a, ch, tk, t_cut, rule.has(ci))
	var seg: Dictionary = {}
	for e in mots:
		if int(e.get("cut", -1)) == ci:
			seg = e          # a second packet in the same cut replaces the first, as in the game
	if seg.is_empty():
		# A cut without a packet for the model only stops *driving* it (Event::MotClear); the model
		# stays in the room on its last pose. Hiding it here made the Ganado vanish for whole cuts
		# (r100s03: 7.37-9.04 s) although the cut still films the room he stands in. The pose has to
		# be held as well: left alone, the tracks glide towards the next cut's first key and the
		# model drifts through the whole cut instead of standing still.
		_hold_tracks(a, tk, [t_cut, float(g0 + gframes - 1) / fps - t_base])
		return 0
	var m = seg.get("motion")
	if m == null or not m.ok:
		return 0
	var f0: int = int(seg.get("frame", 0))
	var t_at: float = float(g0 + f0) / fps - t_base
	if not mots.is_empty() and not attached:
		_vis_key(a, ch, tk, t_at, true)
	# the cut ends the motion even when the file is longer: frames past it belong to the next cut
	var hi: int = mini(int(m.n_frames) - 1, gframes - 1 - f0)
	if hi < 0:
		return 0
	var made: int = RC.add_motion(a, m, String(ch["prefix"]), 0, hi, t_at, fps, tk)
	if not attached:
		# a model hung on a bone (the pistol in a hand) takes its place from that bone and must not
		# also be driven to a room position of its own
		made += RC.add_root_motion(a, m, String(ch["node"]), 0, hi, t_at, fps,
				ch.get("base", Vector3.ZERO), tk["root"])
		# the walk itself: joint 0 of kind 4 is the model matrix, absolute and moving through the
		# cut. Without it both characters stood at their first frame for the whole event.
		made += RC.add_model_matrix_motion(a, m, String(ch["node"]), 0, hi, t_at, fps,
				ch.get("rest0", Vector3.ZERO), tk["root"])
	# A motion can be shorter than its own cut (r100s03 cut 1: 44 frames of motion in a 45-frame
	# cut). Without a key on the cut's last frame the tracks glide into the next cut's first key and
	# the model slides a quarter of a metre in a single frame at the seam: hold the last sample.
	# That key is what the hold_cuts option switches: off, the track keeps its hole and Godot draws
	# a straight line through it - the 117 m jump the option exists to prevent.
	if hold_cuts:
		_hold_tracks(a, tk, [float(g0 + gframes - 1) / fps - t_base])
	return made


## The face (shape) motion of one cut: ExePacket_Shp hands the model a ShapeData and ShapeMove
## advances it one frame per rendered frame, so the weight of each channel is the curve sampled at
## the shape's own frame and divided by 100 (game/shape.cpp CalculateShape_new). A channel with the
## 4 bit set drives the shape table entry named by its "partsNo" byte, which is the blend shape
## index Godot got from the model.
func _put_cut_shape(a: Animation, ch: Dictionary, tk: Dictionary, ci: int, g0: int, gframes: int,
		t_base: float) -> int:
	# Two sets: every shape this cutscene model can be driven by, and those this cut actually
	# drives. Godot holds a track's first key for all time before it, so a shape whose only keys sit
	# in a later cut wears that later pose from frame 0 -- the mouth stood open at the start of the
	# event with the weight it has in cut 3, while cut 1 has no channel for it at all.
	var all := {}
	for e in ch.get("shps", []):
		var mo = e.get("motion")
		if mo == null or not mo.ok:
			continue
		for j in mo.joints.size():
			if (int(mo.joints[j].kind) & 4) != 0:
				all[int(mo.joints[j].parts)] = true
	var seg: Dictionary = {}
	for e in ch.get("shps", []):
		if int(e.get("cut", -1)) == ci:
			seg = e          # a later packet in the same cut replaces the earlier one
	var driven := {}
	var seg_ok := false
	if not seg.is_empty():
		var sm = seg.get("motion")
		if sm != null and sm.ok:
			seg_ok = true
			for j in sm.joints.size():
				if (int(sm.joints[j].kind) & 4) != 0:
					driven[int(sm.joints[j].parts)] = true
	var model_name := ""
	for e in ch.get("shps", []):
		if String(e.get("name", "")) != "":
			model_name = String(e["name"])
			break
	var node := "%s/%s" % [String(ch["node"]), model_name]
	var t_c0: float = float(g0) / fps - t_base
	var t_c1: float = float(g0 + maxi(gframes - 1, 0)) / fps - t_base
	# a cut that carries no channel for a shape holds that shape at zero for its whole span
	for si in all.keys():
		if driven.has(si):
			continue
		var ti2: int = _shape_track(a, tk, node, int(si))
		a.track_insert_key(ti2, t_c0, 0.0)
		a.track_insert_key(ti2, t_c1, 0.0)
	if not seg_ok:
		return 0
	var m = seg.get("motion")
	var f0: int = int(seg.get("frame", 0))
	var hi: int = mini(int(m.n_frames) - 1, gframes - 1 - f0)
	if hi < 0:
		return 0
	var t_at: float = float(g0 + f0) / fps - t_base
	var made := 0
	for j in m.joints.size():
		if (int(m.joints[j].kind) & 4) == 0:
			continue
		var si: int = int(m.joints[j].parts)
		var ti: int = _shape_track(a, tk, node, si)
		for f in hi + 1:
			# the shape bin plays from its own frame 0, and a weight may be negative: the game
			# subtracts such a channel's deltas, so clamping it to zero cut half the expression
			var w: float = m.sample(j, 1, float(f)) / 100.0
			a.track_insert_key(ti, t_at + float(f) / fps, clampf(w, -1.0, 1.0))
		made += 1
	return made


## The value track of one shape channel, created on first use with a zero key at 0 s so that no
## time before its first cut borrows a later pose.
func _shape_track(a: Animation, tk: Dictionary, node: String, si: int) -> int:
	var key := "s%d" % si
	var ti: int = int(tk.get(key, -1))
	if ti >= 0:
		return ti
	ti = a.add_track(Animation.TYPE_VALUE)
	var prop: String = ("w%d" % si) if RC.use_cpu_morphs else ("blend_shapes/shape_%d" % si)
	a.track_set_path(ti, NodePath("%s:%s" % [node, prop]))
	a.track_set_interpolation_type(ti, Animation.INTERPOLATION_LINEAR)
	a.track_insert_key(ti, 0.0, 0.0)
	tk[key] = ti
	return ti


## Cuts that draw a model hung on a bone. r100s03 brings its own scene callback,
## Evt_R100S03_Func (src/st1/r100.cpp:1271-1307): at frame 0 of every cut it sets or clears
## be_flag bit1 -- the display flag (EtcModel.cpp:2558) -- of wep0200, on for cuts 0..4 and
## 13..20 and off for 5..12. The event data never mentions the pistol after cut 0, so the callback
## is the only thing that decides it; the game hardcodes the same numbers in C, and a table is the
## faithful translation of that switch. Verified against the original footage: the pistol is in
## hand at 2 s (cut 1) and 44 s (cut 19) and absent at 26 s (cut 8).
const CUT_CALLBACK_VISIBLE := {
	"wep0200": [0, 1, 2, 3, 4, 13, 14, 15, 16, 17, 18, 19, 20],
}

## Visibility of one character at one instant: the game shows a model only while its motion runs
## (Event::ControlTransFlag), and Godot needs that as an explicit key on the node.


func _vis_key(a: Animation, ch: Dictionary, tk: Dictionary, t: float, on: bool) -> void:
	var ti: int = int(tk.get("vis", -1))
	if ti < 0:
		ti = a.add_track(Animation.TYPE_VALUE)
		var p := String(ch["node"])
		if int(ch.get("attach_part", -1)) >= 0:
			var nm := p.get_file()
			p = "Characters/%s/Skeleton3D/attach_%s/%s" % [String(ch.get("oya", "")), nm, nm]
		a.track_set_path(ti, NodePath(p + ":visible"))
		a.value_track_set_update_mode(ti, Animation.UPDATE_DISCRETE)
		tk["vis"] = ti
	a.track_insert_key(ti, maxf(t, 0.0), on)


## Godot holds a value track's first key for all time before it, so a model whose first packet sits
## in a later cut is drawn from frame 0 in its default pose, standing at the event's origin. That is
## the flat white card that hung by Leon's hand at 4.84 s: obm1000, a prop the event shows from
## 15.78 s. The game never draws a model that is not running: Event::ControlTransFlag
## (event.cpp:586-640) hides every model whose motion is not set (state == -1 -> setMove(0),
## setTrans(0)), and a cut starts with MotClear, which leaves exactly that state until the cut's own
## packet starts the motion. So a visibility track that begins late gets a false key at 0 and the
## model appears where the event first shows it.
func _hide_before_first_key(a: Animation, tracks: Dictionary) -> void:
	for nm in tracks:
		var ti: int = int((tracks[nm] as Dictionary).get("vis", -1))
		if ti < 0 or a.track_get_key_count(ti) == 0:
			continue
		if a.track_get_key_time(ti, 0) <= 0.0:
			continue
		a.track_insert_key(ti, 0.0, false)


## One cut as its own Animation: the camera plus every character the cut drives, with the keys
## moved to the cut's own time (the cut starts at 0 s). `cut_index` is the cut's place in the
## event, which is what picks the character motions, so playing a single cut looks like the
## matching stretch of the whole event.
func cut_scene_animation(c: Dictionary, chars: Array, anim_name: String,
		cut_index: int = -1) -> Animation:
	# a cut of kind `dammy` carries no camera data at all (Event::ExePacket_CamDammy): it keeps the
	# length of its `val.no` frames and has no camera keys, so the camera stays where the previous
	# cut left it
	var a: Animation
	if c.motion != null:
		a = camera_animation(c.motion, anim_name)
	else:
		a = Animation.new()
		a.loop_mode = Animation.LOOP_NONE
	var tracks: Dictionary = _new_tracks(chars)
	var g0: int = int(c.start)
	var t_base: float = float(g0) / fps
	for ch in chars:
		var tk: Dictionary = tracks[String(ch["name"])]
		_put_cut_motion(a, ch, tk, cut_index, g0, int(c.frames), t_base)
		_put_cut_shape(a, ch, tk, cut_index, g0, int(c.frames), t_base)
	_hide_before_first_key(a, tracks)
	a.length = maxf(a.length, float(c.frames) / fps)
	return a


# ---------------------------------------------------------------- character motions

## A motion played on a skeleton: one rotation track per rotating joint, the root translation as a
## position track. Joints flagged as IK (kind & 0x30) get their `pos` keys skipped - those are the
## chain's model-space targets (game/ik.cpp), and using them as translations folds the limbs.
func skeleton_animation(m, _anim_name: String, root_path: String = "Skeleton3D") -> Dictionary:
	var a := Animation.new()
	a.length = float(m.max_frame) / fps if m.max_frame > 0 else 0.0
	a.loop_mode = Animation.LOOP_NONE
	var rot_tracks := 0
	var pos_tracks := 0
	var skipped_pos := 0
	for i in range(m.joints.size()):
		var tgt: String = m.target(i)
		if tgt == "rot" or int(m.joints[i].kind) == 0x40:
			var rt := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(rt, NodePath("%s:j%02d" % [root_path, i]))
			for f in range(m.max_frame + 1):
				var ang: Vector3 = m.sample_vec(i, float(f))
				a.track_insert_key(rt, float(f) / fps, Fcv.rot_matrix(ang).get_rotation_quaternion())
			rot_tracks += 1
		elif tgt == "pos":
			if m.is_ik(i) or m.is_ik_target(i):
				skipped_pos += 1
				continue
			var tp := a.add_track(Animation.TYPE_POSITION_3D)
			a.track_set_path(tp, NodePath("%s:j%02d" % [root_path, i]))
			for f in range(m.max_frame + 1):
				a.track_insert_key(tp, float(f) / fps, m.sample_vec(i, float(f)) * unit_scale)
			pos_tracks += 1
	return {"animation": a, "rot_tracks": rot_tracks, "pos_tracks": pos_tracks,
			"ik_skipped": skipped_pos}


## Bones for a motion's skeleton: one per joint, named after it, parented to joint 0 when there is
## a root (the model's own part tree is not in the motion, so this is a stand-in rig).
func make_skeleton(m) -> Skeleton3D:
	var sk := Skeleton3D.new()
	sk.name = "Skeleton3D"
	for i in range(m.joints.size()):
		var b := sk.add_bone("j%02d" % i)
		if i > 0:
			sk.set_bone_parent(b, 0)
	return sk


# ---------------------------------------------------------------- characters

## The models the event builds, from the packets that name them (include/event.h, EvtPacket union):
##  * 3 SetOm    `mod`   {name 0x10, bin 0x1C, tpl 0x4C}: the body model and its palette;
##  * 4 SetParts `parts` {name 0x10, oya 0x1C, bin 0x28, tpl 0x58}: extra parts hung on a body;
##  * 9 Pos      `pos`   {name 0x10, pos[3] 0x28 in mm, rot[3] 0x34 in degrees}: where it stands;
##  * 11 Mot     `mod`   {name 0x10, bin 0x1C}: the motion that drives it.
## The last Pos of a name wins, the way Event::ExePacket_Pos sets the model on its own matrix.
func read_models(path: String) -> Dictionary:
	var d := FileAccess.get_file_as_bytes(path)
	if d.is_empty():
		return {"ok": false, "error": "no file: " + path}
	var stream: Dictionary = read_packets(d)
	if not stream.get("ok", false):
		return stream
	var order: Array = []
	var by_name := {}
	# A Mot packet says which cut it belongs to and which frame inside that cut, so the cut lengths
	# are what put every character on the same timeline as the cameras (event.cpp: EvtPacket frame).
	var cut_len: Array = []
	var evd: Dictionary = Parser.parse_event(d)
	var ebins := {}
	if evd.get("ok", false):
		for it in evd.items:
			ebins[String(it.label)] = it.data
	for pk in stream.packets:
		if int(pk.id) == CUT_CAM:
			var bn := String(pk.get("name", ""))
			var fr := 0
			if ebins.has(bn):
				var cm = Fcv.parse(ebins[bn])
				if cm != null and cm.ok:
					fr = int(cm.max_frame) + 1
			cut_len.append(fr)
		elif int(pk.id) == CUT_DAMMY:
			cut_len.append(int(pk.get("frames", 0)))
	var cut_start: Array = []
	var acc := 0
	for l in cut_len:
		cut_start.append(acc)
		acc += int(l)
	var shps: Array = []
	for pk in stream.packets:
		var o: int = int(pk.offset)
		match int(pk.id):
			SET_OM:
				var nm := Parser._ascii_z(d, o + 0x10, 0x0C)
				if nm == "":
					continue
				var m := {"name": nm, "bin": Parser._ascii_z(d, o + 0x1C, 0x30),
						"tpl": Parser._ascii_z(d, o + 0x4C, 0x30), "mot": "", "start": 0,
						"pos": Vector3.ZERO, "rot": Vector3.ZERO, "parts": [], "mots": [],
						"oya": "", "attach_part": -1}
				by_name[nm] = m
				order.append(m)
			SET_PARTS:
				var oya := Parser._ascii_z(d, o + 0x1C, 0x0C)
				if by_name.has(oya):
					(by_name[oya]["parts"] as Array).append({
							"name": Parser._ascii_z(d, o + 0x10, 0x0C),
							"bin": Parser._ascii_z(d, o + 0x28, 0x30),
							"tpl": Parser._ascii_z(d, o + 0x58, 0x30)})
			SET_POS:
				var nm3 := Parser._ascii_z(d, o + 0x10, 0x0C)
				if by_name.has(nm3):
					var m3: Dictionary = by_name[nm3]
					m3["pos"] = Vector3(float(Parser.be_s32(d, o + 0x28)),
							float(Parser.be_s32(d, o + 0x2C)),
							float(Parser.be_s32(d, o + 0x30))) * unit_scale
					m3["rot"] = Vector3(float(Parser.be_s32(d, o + 0x34)),
							float(Parser.be_s32(d, o + 0x38)),
							float(Parser.be_s32(d, o + 0x3C)))
					# EvtPos flag 0x40000000 -> OyaSetObj18(m, oya, partsNo) (event.cpp:1126-1131):
					# the model is not placed in the room, it hangs on a part of another model --
					# this is how the pistol sits in Leon's hand instead of standing at the origin
					var oya3 := Parser._ascii_z(d, o + 0x1C, 0x0C)
					if (int(pk.flag) & 0x40000000) != 0 and oya3 != "":
						m3["oya"] = oya3
						m3["attach_part"] = Parser.be_s32(d, o + 0x40)
			SET_MOT:
				var nm4 := Parser._ascii_z(d, o + 0x10, 0x0C)
				if by_name.has(nm4):
					var m4: Dictionary = by_name[nm4]
					var ci: int = clampi(int(pk.cut), 0, cut_start.size() - 1)
					var base: int = int(cut_start[ci]) if cut_start.size() > 0 else 0
					var fr4: int = maxi(0, int(pk.frame))
					# every cut carries its own Mot packet per model, and packet 6 opens a cut by
					# clearing all model motions (event.cpp: Event::MotClear + ExePacket_Mot), so a
					# model with no packet in this cut is not animated there at all -- keeping the
					# first packet for the whole event is what left cut 1 playing cut 0's motion
					(m4["mots"] as Array).append({"cut": int(pk.cut), "frame": fr4,
							"bin": Parser._ascii_z(d, o + 0x1C, 0x30), "start": base + fr4})
					if String(m4["mot"]) == "":
						m4["mot"] = Parser._ascii_z(d, o + 0x1C, 0x30)
						m4["start"] = base + fr4
			SET_SHP:
				# ExePacket_Shp -> ShapeSet (event.cpp:1215-1228, game/shape.cpp): a model of the
				# event (Leon's cutscene head ev0001) gets a morph animation. The bin is a shape
				# motion: same header as a motion file, its "partsNo" bytes are shape table indices.
				var nm5 := Parser._ascii_z(d, o + 0x10, 0x0C)
				if nm5 != "":
					shps.append({"cut": int(pk.cut), "frame": maxi(0, int(pk.frame)), "name": nm5,
							"bin": Parser._ascii_z(d, o + 0x1C, 0x30)})
	return {"ok": true, "models": order, "packets": stream.packets.size(), "path": path,
			"shps": shps}


## The event's own bodies: mesh, palette and motion come out of the event's bins, the placement out
## of its Pos packets. Returns {ok, root, built, skipped, placed, models}.
func build_characters(path: String, opts: Dictionary = {}) -> Dictionary:
	# the CPU path (Re4Morph.gd) replaces the engine's blend shapes: the renderer drops a surface
	# that carries more than one target, and every weight has to reach the vertices anyway
	RC.use_cpu_morphs = bool(opts.get("face_morphs", true))
	RC.use_blend_shapes = false
	RC.use_hair = bool(opts.get("hair", true))
	RC.hair_gravity = float(opts.get("hair_gravity", 1.0))
	# the two other cloth chains the game runs on Leon: the jacket tails (parts 86..109) and the
	# holster strap (parts 29..30). Both are CPU solvers as well, so a scene can carry them or not
	RC.use_coat = bool(opts.get("coat", true))
	RC.use_holster = bool(opts.get("holster", false))
	var rm: Dictionary = read_models(path)
	if not rm.get("ok", false):
		return rm
	var d := FileAccess.get_file_as_bytes(path)
	var ev: Dictionary = Parser.parse_event(d)
	if not ev.get("ok", false):
		return ev
	var bins := {}
	for it in ev.items:
		bins[String(it.label)] = it.data
	var ext := EXT.new(path.get_base_dir())
	var root := Node3D.new()
	root.name = "Characters"
	var built := 0
	var skipped: Array = []
	var placed: Array = []
	# {model name: {"pos": Vector3 in mm, "rot": Vector3 in degrees}} — the room script's own
	# placement for models the event itself leaves at the origin.
	var anchors: Dictionary = opts.get("anchors", {})
	hold_cuts = bool(opts.get("hold_cuts", true))
	var rigs: Array = []
	# one parsed motion per bin name: a cut names a file for one model only, but the same name can
	# come back in a later cut, and parsing a .fcv twice costs more than holding it
	var mot_cache := {}
	# Entries the event itself already names, per character: the set-up code's parts are added only
	# for what the event does not bring (Leon's head, hair and hands are never inside an .evd).
	var used := {}
	for m0 in rm.models:
		var l0 := ext.lookup(String(m0["bin"]))
		if not l0.is_empty():
			var st0 := EXT.stem(String(m0["bin"]))
			if not used.has(st0):
				used[st0] = {}
			(used[st0] as Dictionary)[int(l0["entry"])] = true
	for m in rm.models:
		var bin_path := String(m["bin"])
		var data: PackedByteArray = bins.get(bin_path, PackedByteArray())
		if data.is_empty():
			data = ext.read(bin_path)
		if data.is_empty():
			skipped.append("%s: not in the event, nor next to it" % bin_path)
			continue
		var mesh: Dictionary = MB.parse(data)
		if not mesh.get("ok", false):
			skipped.append("%s: %s" % [bin_path, mesh.get("error", "")])
			continue
		var texs: Array = _palette(bins, ext, String(m["tpl"]))
		var mot_path := String(m["mot"])
		var motion = null
		var mots: Array = []
		for e in m.get("mots", []):
			var fm = _motion(bins, ext, String(e["bin"]), mot_cache)
			if fm == null:
				continue
			mots.append({"cut": int(e["cut"]), "frame": int(e["frame"]), "motion": fm,
					"bin": String(e["bin"])})
		if not mots.is_empty():
			motion = mots[0]["motion"]
		var nm := String(m["name"])
		var ch: Dictionary = RC.build(mesh, motion, nm, texs, {"animate": false})
		if not ch.get("ok", false):
			skipped.append("%s: %s" % [nm, ch.get("error", "")])
			continue
		var node: Node3D = ch["root"]
		var rot: Vector3 = m["rot"]
		# The event only carries a Pos packet for the pistol hung on Leon's hand: the player and
		# the Ganado are the room's own objects, already standing in the village when the cut
		# starts (Event::ExePacket_Pos has nothing for them, and packet 0xA PosPl is unused in
		# event.cpp:1145). Their place therefore comes from the room script, which sets the two
		# positions right after the cutscene (src/st1/r100.cpp:866-881) — the same spot the cut
		# is filmed from. An anchor only fills a model the event leaves at the origin.
		var anchor: Dictionary = anchors.get(nm, {})
		var base: Vector3 = m["pos"]
		# The motion's own model matrix is the authority when it has one: joint 0 of kind 4 on part
		# 0 is the model's absolute place in the room, in millimetres, and the packets carry it for
		# every cut (r100s03: Leon at (-83.006, 1.931, -33.152) when the event opens). The anchor
		# below is only the fallback for a model the event leaves at the origin with no such joint.
		var skel = ch.get("skeleton")
		var rest0 := Vector3.ZERO
		if skel is Skeleton3D and (skel as Skeleton3D).get_bone_count() > 0:
			# bone 0's *rest* is the origin: what lifts the hips 1.14 m is the pose the model is
			# built with, so the offset comes from the posed bone, not from get_bone_rest
			rest0 = (skel as Skeleton3D).get_bone_global_pose(0).origin
		var mm := RC.model_matrix_at(motion, 0)
		if mm != Vector3.ZERO:
			base = mm * unit_scale - rest0
			# The model matrix carries position only: the joint is kind 4 on part 0, a translation.
			# Facing still comes from the anchor's rot and from the bone tracks on top of it — see
			# EVENT_ANCHORS for why the Ganado's yaw is zero rather than the room's -79.6 deg.
			rot = anchor.get("rot", rot)
		elif base.length() < 0.001 and not anchor.is_empty():
			base = (anchor["pos"] as Vector3) * unit_scale
			rot = anchor.get("rot", rot)
			# The root-motion track writes *absolute* metres onto a node that already sits under
			# this one, so the anchor would count twice and throw the character tens of metres off.
			# Feeding the anchor back as the track's offset makes the track relative to it again.
			ch["root_off"] = base
		ch["rest0"] = rest0
		node.transform = Transform3D(Basis.from_euler(
				Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z)), EULER_ORDER_YXZ),
				base)
		root.add_child(node)
		# the rest of the character: head, hair, eyes, hands, costume, hung on the body's skeleton.
		# Only the body itself gets them: the event also names a weapon and props that sit in the
		# same folder (em/pl00), and hanging Leon's head on a pistol is not what the game does.
		var st := EXT.stem(bin_path)
		var own := ext.lookup(bin_path)
		var skip_entries: Dictionary = used.get(st, {})
		var attached := 0
		var part_list: Array = EXT.parts_of(st) if EXT.is_body(st, int(own.get("entry", -1))) else []
		for at in part_list:
			if skip_entries.has(int(at["bin"])):
				continue
			var b: PackedByteArray = ext.read_entry(String(at["archive"]), int(at["bin"]))
			if b.is_empty():
				continue
			var pm: Dictionary = MB.parse(b)
			if not pm.get("ok", false):
				skipped.append("%s %s: %s" % [nm, at["role"], pm.get("error", "")])
				continue
			var pt: Array = TP.palette_textures(ext.read_entry(String(at["archive"]), int(at["tpl"])))
			var att: MeshInstance3D = RC.attach_mesh(node, ch["skin"], pm, pt, String(at["role"]))
			if att != null:
				# cPlLeon::setModel hangs the knife on the skeleton and then calls
				# Body->setKnife(false) (pl_leon.cpp:99-100), and cPlBody::setKnife zeroes the
				# matrix diagonal of that model (include/pl_body.h:61-77) — it stays in the rig but
				# nothing of it is drawn until pl_knife.cpp turns it on for a knife move.
				if String(at["role"]) == "knife":
					att.visible = false
				attached += 1
		# The event's own models for this body: packet SetParts -> ExePacket_SetPartsSub
		# (event.cpp:960-994) reads the bin and tpl the packet names, finds the parent model by its
		# `oya` name and addModel()s the result onto that body's skeleton. Leon's cutscene head is
		# one of them: ev0001 has 1473 vertices where the in-game head has 542 and its face 475, and
		# it takes the head's place — the game draws the event head instead of the in-game one, so
		# the in-game head, hair and face are hidden once it is there.
		var ev_head := false
		var _ev_eyes := false
		var ev_hands := false
		var ev_costume := false
		for p in m.get("parts", []):
			var pname := String(p["name"])
			# ev0002 is the pair of eyeballs of the event head: two 132-polygon shells at
			# x -0.04..-0.01 and 0.01..0.04, y 1.71..1.74, z 0.06..0.08, in front of the face,
			# with their own palette ev0002_r100_s03.tpl. Without it the head showed hollow
			# eye sockets, and these are what the game draws in place of the flat eye pieces.
			var pdata: PackedByteArray = bins.get(String(p["bin"]), PackedByteArray())
			if pdata.is_empty():
				# only the models stored inside the .evd: the other names of the packet are files
				# of the player archive, and those are the parts the table above already hangs
				continue
			var ppm: Dictionary = MB.parse(pdata)
			if not ppm.get("ok", false):
				skipped.append("%s part %s: %s" % [nm, pname, ppm.get("error", "")])
				continue
			var ptp: PackedByteArray = bins.get(String(p["tpl"]), PackedByteArray())
			var ppal: Array = TP.palette_textures(ptp) if not ptp.is_empty() else texs
			var pmi: MeshInstance3D = RC.attach_mesh(node, ch["skin"], ppm, ppal, pname)
			if pmi == null:
				skipped.append("%s part %s: mesh build failed" % [nm, pname])
				continue
			attached += 1
			# ev0003 is the pair of cutscene hands: the same 324+114-vertex shells as the archive
			# hand entry, but weighted across the fingers — bones 10 and 34..48 for the right hand,
			# 16 and 49..63 for the left. The archive hands sit on two bones only ([9,10] and
			# [15,16]), so drawing those is what kept the hands frozen. ev0003 stays visible and
			# the archive hands are hidden below.
			if pname in ["ev0001", "ev1001"]:
				ev_head = true
			if pname in ["ev0002", "ev1002"]:
				_ev_eyes = true
			if pname in ["ev0003", "em100r", "em100l"]:
				ev_hands = true
			if pname == "ev000e":
				ev_costume = true
		if ev_head:
			# The event model is a higher-detail *face* shell: the head keeps the eyes (its parts
			# 01/02 are two 38-polygon eye pieces at y 1.64..1.68, pl_leon.cpp sets their be_flag
			# 0x40) and the hair keeps its 39 alpha-masked cards, so only the in-game face is
			# replaced — hiding the head took Leon's eyes away and hiding the hair his fringe.
			# The event model is a higher-detail head, so it takes the place of the in-game one
			# (the in-game head drawn on top of it is what made the ear look smooth and the
			# face flatter). Its eyes come from ev0002 and the fringe keeps the in-game hair:
			# its 39 alpha-masked cards are what the game draws over the head.
			for c in node.get_children():
				if c is MeshInstance3D:
					var cn := String(c.name)
					# The event ships its own head, eyes, hands and jacket and the game draws
					# those instead of the body's: ev0003 is the same 439+153-polygon glove as
					# the archive's hand entry, so both drawn at once made the fist a crumpled
					# double. The hair stays: the event head carries none.
					if cn == "face":
						c.visible = false
					elif ev_head and cn == "head":
						c.visible = false
					elif ev_costume and cn == "costume":
						c.visible = false
					elif ev_hands and (cn == "right hand" or cn == "left hand"):
						# the event hands replace them: same shells, but the fingers of the
						# archive pair are rigid, which is why the hand looked frozen
						c.visible = false
		built += 1
		# the face (shape) motions of this body's own models: packet 12 gives the shape motion to
		# a model of the event, and the channels it carries index that model's shape table
		var shps: Array = []
		var pnames := {}
		for p in m.get("parts", []):
			pnames[String(p["name"])] = true
		for e in rm.get("shps", []):
			if not pnames.has(String(e["name"])):
				continue
			var sb: PackedByteArray = bins.get(String(e["bin"]), PackedByteArray())
			if sb.is_empty():
				continue
			var sm = Fcv.parse(sb)
			if sm == null or not sm.ok:
				continue
			shps.append({"cut": int(e["cut"]), "frame": int(e["frame"]),
					"name": String(e["name"]), "motion": sm})
		if not bool(opts.get("face_morphs", true)):
			shps.clear()
		var heads: Array = mesh.get("heads", [])
		var root_off := Vector3.ZERO
		if not heads.is_empty():
			root_off = (heads[0].get("center", Vector3.ZERO) as Vector3) * 0.001
		rigs.append({"name": nm, "root_off": root_off, "base": base, "rest0": rest0,
				"prefix": "Characters/%s/Skeleton3D" % nm, "node": "Characters/" + nm,
				"motion": motion, "mots": mots, "oya": String(m.get("oya", "")),
				"attach_part": int(m.get("attach_part", -1)),
				"pos": (m.get("pos", Vector3.ZERO) as Vector3),
				"rot": (m.get("rot", Vector3.ZERO) as Vector3),
				"start": int(m.get("start", 0)), "shps": shps})
		placed.append({"name": nm, "bin": bin_path, "mot": mot_path,
				"parts": (m["parts"] as Array).size(), "textures": texs.size(),
				"bones": int(ch.get("bones", 0)), "attached": attached,
				"start": int(m.get("start", 0)), "tracks": int(ch.get("tracks", 0)),
				"mots": mots.size(), "attach_part": int(m.get("attach_part", -1)),
				"seconds": float(ch.get("duration", 0.0))})
	# Obj18 children: a model the event hangs on a part of another one (EvtPos flag 0x40000000, the
	# pistol in Leon's hand) becomes a child of that part's bone. Godot resolves animation track
	# paths from the player's root node, so the reparent does not break the tracks built for it.
	var by_node := {}
	for n in root.get_children():
		by_node[String(n.name)] = n
	for r in rigs:
		var part := int(r.get("attach_part", -1))
		if part < 0:
			continue
		if not bool(opts.get("weapon", true)):
			# The model stays in the tree instead of being freed: its motion tracks are already
			# built against this path, and a missing node would just log a warning per track.
			var off := by_node.get(String(r["name"]), null) as Node3D
			if off != null:
				off.visible = false
			continue
		var child_n := by_node.get(String(r["name"]), null) as Node3D
		var parent_n := by_node.get(String(r.get("oya", "")), null) as Node3D
		if child_n == null or parent_n == null:
			continue
		var skel := parent_n.get_node_or_null("Skeleton3D") as Skeleton3D
		if skel == null or part >= skel.get_bone_count():
			skipped.append("%s: no part %d on %s" % [String(r["name"]), part,
					String(r.get("oya", ""))])
			continue
		var bone := RC.bone_node(skel, part, "attach_" + String(r["name"]))
		child_n.get_parent().remove_child(child_n)
		bone.add_child(child_n)
		# The Pos packet also carries the model's own pos/rot, and the engine multiplies that local
		# matrix by the parent part's matrix (obj18SetOya, obj18.cpp:414) rather than dropping it.
		# Ignoring it is what left the pistol floating above the palm.
		var lrot: Vector3 = (r.get("rot", Vector3.ZERO) as Vector3) * (PI / 180.0)
		var lpos: Vector3 = r.get("pos", Vector3.ZERO) as Vector3
		child_n.transform = Transform3D(Basis.from_euler(lrot), lpos)
	return {"ok": true, "root": root, "built": built, "skipped": skipped, "placed": placed,
			"rigs": rigs, "models": (rm.models as Array).size()}


## The palette of a model: from the event's bins when it carries the TPL, else from the archive
## next to the event.
func _palette(bins: Dictionary, ext, name: String) -> Array:
	if name == "":
		return []
	var b: PackedByteArray = bins.get(name, PackedByteArray())
	if b.is_empty():
		b = ext.read(name)
	return TP.palette_textures(b) if not b.is_empty() else []


## A motion by its bin name, from the event's own bins or from next to the event, parsed once per
## name. A file that does not parse gives null and is not tried again.
func _motion(bins: Dictionary, ext, name: String, cache: Dictionary):
	if name == "":
		return null
	if cache.has(name):
		return cache[name]
	var b: PackedByteArray = bins.get(name, PackedByteArray())
	if b.is_empty():
		b = ext.read(name)
	var fm = null
	if not b.is_empty():
		fm = Fcv.parse(b)
		if fm != null and not fm.ok:
			fm = null
	cache[name] = fm
	return fm


## Marks a built subtree: the editor only saves a node when its owner is the scene root.
static func set_owner(n: Node, o: Node) -> void:
	for c in n.get_children():
		c.owner = o
		set_owner(c, o)


# ---------------------------------------------------------------- the scene

## Big-endian u32, the byte order of the event container.
static func _be32(d: PackedByteArray, o: int) -> int:
	if o < 0 or o + 4 > d.size():
		return 0
	return (d[o] << 24) | (d[o + 1] << 16) | (d[o + 2] << 8) | d[o + 3]


## Every asset the event carries, name -> bytes. EventData keeps them in one table: u32 packet start,
## packet size, asset count and table offset at 64/68/72/76; each 64-byte record is a 48-byte name,
## then the byte offset of the asset **from the start of the file** and its size (`event_data.cpp`,
## `asset(name)`). The offsets are absolute, not relative to field 64: the first asset starts at
## 18080, which is exactly where the 125-record table ends (10080 + 125 * 64), and that is how the
## base was pinned down. The game reads the cut's `etc/<evt>_NNN.lit` straight out of there
## (`event_playback.cpp`), so those light environments are never loose files beside the .evd.
static func evd_assets(path: String) -> Dictionary:
	var out := {}
	if path == "" or not FileAccess.file_exists(path):
		return out
	var d := FileAccess.get_file_as_bytes(path)
	if d.size() < 80:
		return out
	var n: int = _be32(d, 72)
	var table: int = _be32(d, 76)
	if n <= 0 or n > 4096 or table + n * 64 > d.size():
		return out
	for i in n:
		var o: int = table + i * 64
		var nm: String = Parser._ascii_z(d, o, 48)
		var a: int = _be32(d, o + 48)
		var sz: int = _be32(d, o + 52)
		if nm == "" or sz <= 0 or a < 0 or a + sz > d.size():
			continue
		out[nm] = d.slice(a, a + sz)
	return out


## Stand-in for a tree that keeps the light environments as loose files.
## Where a cut's own light environment may sit relative to the .evd: the pack names it from the game
## root (`event/r100/s03/etc/s03_008.lit`), while an extracted tree may keep it beside the Evd folder,
## one or two levels up, or under a `game/` prefix.
static func lit_candidates(evd_path: String, rel: String) -> Array:
	if rel == "":
		return []
	var dir: String = evd_path.get_base_dir()
	var out: Array = []
	for up in ["", "..", "../.."]:
		var b: String = dir if up == "" else dir.path_join(up).simplify_path()
		out.append(b.path_join(rel))
		out.append(b.path_join("game/" + rel))
	return out


## Builds the node tree: Node3D with a Camera3D and an AnimationPlayer holding one animation per
## cut plus "cuts" (the whole event in order). Returns {root, player, info}.
## Where the room's own script stands a model the event never places.
## The event itself carries nothing: `read_models` gives the player pos (0,0,0), the only Pos packet
## is the pistol in his hand, and neither his motion nor the Ganado's has a kind-1 model-matrix joint
## (probe: no `:position` track came out of the build at all). So the only evidence of where they
## stand *during the cut* is the cut camera: its first frame is 0.68 m from this spot and composed
## around the boots, which is what the opening shot of s03 actually shows (5 s render: floor boards
## and boots at 0.00 s).
## r100.cpp:866-881 does place the player — (-82910, 860, -38480), ang.y 1.75 rad — but that runs
## *after* the event finishes, and rendered it puts him 4.8 m behind the cut camera: 0.00 and 2.00 s
## came out as an empty room. That is the spot for the fight that follows, not for the cut.
const EVENT_ANCHORS := {
	"r100s03": {
		"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
		# The room script's own ang.y (-1.39 rad, -79.638 deg) is not applied: in our frame it turns him
		# across Leon's line instead of facing the room, and the motion's bone tracks already carry the
		# facing on top. Rendered both ways at 12.41 s: with the yaw he leans over the table side-on to
		# the cut camera, with zero he faces the fireplace the way the game shows him.
		"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, 0.0, 0)},
	},
}


static func event_anchors(event_name: String) -> Dictionary:
	return EVENT_ANCHORS.get(event_name, {})


func build_event_scene(path: String, opts: Dictionary = {}) -> Dictionary:
	if opts.has("fps"):
		fps = float(opts.fps)
	if opts.has("unit_scale"):
		unit_scale = float(opts.unit_scale)
	var ev: Dictionary = read_cuts(path)
	if not ev.ok:
		return {"ok": false, "error": ev.error}
	var root := Node3D.new()
	root.name = path.get_file().get_basename()
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.current = true          # so the editor's 3D view and the running scene both use it
	cam.near = 0.05
	# the game projects at 4:3 (`camera.cpp:98`) and its fov track is the vertical angle of that frame
	# (`cam_motion.cpp:95`). `fov_gc` keeps the height and shrinks the angle to the cinesco band, so the
	# picture is the console's with no bars at all; `fov_gc_wide` keeps the width instead
	fov_gc = bool(opts.get("fov_gc", false))
	fov_wide = bool(opts.get("fov_gc_wide", false))
	if fov_gc and fov_wide:
		cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.far = 4000.0
	root.add_child(cam)
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	root.add_child(player)
	player.root_node = player.get_path_to(root)
	# characters first: their motions are inserted into the camera's cuts, so the timeline has to
	# know them before the animations are built
	var chars := {"built": 0, "skipped": [], "models": 0, "rigs": []}
	if bool(opts.get("characters", true)):
		var cr: Dictionary = build_characters(path, opts)
		if cr.get("ok", false):
			root.add_child(cr.root)
			set_owner(cr.root, root)
			chars = cr
		else:
			errors.append("characters: %s" % cr.get("error", ""))
	var rigs: Array = chars.get("rigs", [])
	# Depth of field per cut. The event loads its own etc/<evt>_NNN.lit with packet 0x0e
	# (Event::ExePacket_Lit, event.cpp:1284), and Filter01Trans reads the focus out of that set every
	# frame. Those files sit inside the .evd itself (evd_assets), so the table comes first; a loose
	# copy on disk and then the room's own LIT set are only labelled stand-ins.
	var filters: Array = []
	if bool(opts.get("filters", false)):
		var assets: Dictionary = evd_assets(path)
		var room_das: String = ""
		if bool(opts.get("lit_fallback", true)):
			room_das = FLT.find_room_das(path)
		var room_envs: Array = FLT.room_envs(room_das)
		var _used_evd := 0
		var used_room := 0
		var missing := 0
		for c in ev.cuts:
			var lit_name: String = String(c.get("lit", ""))
			var blob: PackedByteArray = assets.get(lit_name, PackedByteArray())
			if not blob.is_empty():
				_used_evd += 1
			if blob.is_empty():
				for cand in lit_candidates(path, lit_name):
					if FileAccess.file_exists(cand):
						blob = FileAccess.get_file_as_bytes(cand)
						break
			if not blob.is_empty():
				filters.append(FLT.attributes_of(FLT.focus_of_lit(blob)))
			elif not room_envs.is_empty():
				var k: int = mini(filters.size(), room_envs.size() - 1)
				filters.append(FLT.attributes_of(room_envs[k]))
				used_room += 1
			else:
				filters.append(null)
				missing += 1
		if used_room > 0:
			errors.append("filters: %d cuts have no event .lit, the room's LIT set stands in" % used_room)
		if missing > 0:
			errors.append("filters: %d cuts have no light environment at all" % missing)
		for i in filters.size():
			if filters[i] != null:
				cam.attributes = filters[i]
				break
	var lib := AnimationLibrary.new()
	# One Animation per cut. In the single "cuts" track the last frame of a cut and the first frame
	# of the next one are neighbours on the same track, so Godot interpolates across the seam, and
	# at 60 fps that seam shows 1-2 frames of a pose the game never draws: it switches the cut
	# outright. Split, every cut counts from 0 s and there is no span between them.
	var split := bool(opts.get("split_cuts", false))
	var start_anim := "cuts"
	var order: Array = []
	var ci := 0
	for c in ev.cuts:
		var nm := "cut%02d_%s" % [ci + 1, String(c.name).get_basename()]
		# without the split only a cut with a camera gets its own animation; with it every cut
		# does, dammy ones included, so a walk through the cuts has no hole
		if c.motion != null or split:
			lib.add_animation(nm, cut_scene_animation(c, rigs, nm, ci))
			if split:
				order.append(nm)
		if split and ci == 0:
			start_anim = nm
		ci += 1
	lib.add_animation("cuts", cut_animation(ev, rigs, filters))
	# The event's own sound goes into the timeline as an Audio Playback Track with its key at 0.0:
	# the game starts the wav together with the first cut of the event, not from a separate player.
	if bool(opts.get("sound", true)):
		var snd_path := String(opts.get("audio", ""))
		if snd_path.is_empty():
			var guess := "res://audio/%s.wav" % path.get_file().get_basename()
			if ResourceLoader.exists(guess):
				snd_path = guess
			else:
				var ad := DirAccess.open("res://audio")
				var wavs: Array = []
				if ad != null:
					for f in ad.get_files():
						var n := String(f).trim_suffix(".import")
						if n.ends_with(".wav") and not wavs.has(n):
							wavs.append(n)
					wavs.sort()
				if not wavs.is_empty():
					snd_path = "res://audio/%s" % wavs[0]
		if snd_path.is_empty():
			errors.append("sound: no wav next to the importer")
		else:
			var snd: AudioStream = load(snd_path)
			if snd == null:
				errors.append("sound: %s did not load" % snd_path)
			else:
				var aplayer := AudioStreamPlayer.new()
				aplayer.name = "EventAudio"
				root.add_child(aplayer)
				# the track goes on the animation the scene starts with: "cuts" normally, the first
				# cut when the cuts are split (the game starts the wav with the first cut too)
				var ca: Animation = lib.get_animation(start_anim)
				var at: int = ca.add_track(Animation.TYPE_AUDIO)
				ca.track_set_path(at, root.get_path_to(aplayer))
				ca.audio_track_insert_key(at, 0.0, snd, 0.0, 0.0)
	# the fade and the window mirror sit on the same "cuts" animation as the cameras and the sound
	_build_fade(root, lib.get_animation(start_anim), ev, opts)
	_build_texrender(root, lib.get_animation(start_anim), ev, opts)
	player.add_animation_library("", lib)
	if split and not order.is_empty():
		# the cuts have to follow each other, and an AnimationPlayer does not do that by itself:
		# the importer's own script plays them in order and holds cut 1's sound on the first cut
		var chain: Script = load("res://re4/CutChain.gd")
		if chain != null:
			player.set_script(chain)
			player.set("cut_order", PackedStringArray(order))
	return {"ok": true, "root": root, "player": player, "info": {
			"cuts": ev.cuts.size(), "animations": lib.get_animation_list().size(),
			"start_anim": start_anim,
			"total_frames": ev.total_frames, "seconds": float(ev.total_frames) / fps,
			"packets": ev.packets, "fps": fps, "unit_scale": unit_scale,
			"characters": int(chars.get("built", 0)),
			"character_models": int(chars.get("models", 0)),
			"skipped": chars.get("skipped", []),
			"placed": chars.get("placed", [])}}


# ---------------------------------------------------------------- fade and window mirror

## Full-screen fade. game/fade.cpp keeps four colour slots and draws them over everything; FadeSetW
## (no, time, ...) takes slot `no`, and its high bit says which way it goes: with the bit set the
## slot runs black->clear (fade in), without it clear->black (fade out), over `time` frames. r120
## drives this from the room script (r120.cpp: FadeSetW(2, 0, 0, 0) on the first frame,
## FadeSetW(0x80000002, 60, 0, 0) at frame 120, FadeSetW(2, 60, 0, 0) on the cut that leaves the
## car), so the .evd carries nothing about it and the import has to be told.
func _build_fade(root: Node3D, a: Animation, ev: Dictionary, opts: Dictionary) -> void:
	var fade_in := bool(opts.get("fade_in", false))
	var fade_out := bool(opts.get("fade_out", false))
	if a == null or not (fade_in or fade_out):
		return
	var layer := CanvasLayer.new()
	layer.name = "Fade"
	layer.layer = 100
	root.add_child(layer)
	var rect := ColorRect.new()
	rect.name = "FadeRect"
	rect.color = Color(0.0, 0.0, 0.0, 1.0 if fade_in else 0.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var total := float(ev.total_frames) / fps
	var hold := clampf(float(opts.get("fade_in_start", 0.0)), 0.0, maxf(0.0, total))
	var dur := clampf(float(opts.get("fade_time", 1.0)), 0.02, maxf(0.02, total))
	var ti := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(ti, String(root.get_path_to(rect)) + ":color:a")
	a.track_set_interpolation_type(ti, Animation.INTERPOLATION_LINEAR)
	if fade_in:
		a.track_insert_key(ti, 0.0, 1.0)
		a.track_insert_key(ti, hold, 1.0)
		a.track_insert_key(ti, hold + dur, 0.0)
	else:
		a.track_insert_key(ti, 0.0, 0.0)
	if fade_out:
		a.track_insert_key(ti, maxf(hold + dur, total - dur), 0.0)
		a.track_insert_key(ti, total, 1.0)


## The car window of r120. The game mirrors nothing geometrically: TexRenderInit() makes an EFB
## copy (r120.cpp:54, 0x100 texels, wrap 1), the models registered with TexRenderModAddOt are drawn
## into it (r120.cpp:574, the driver pl0010), CopyTexRenderMgr() stores the finished frame, and
## MirrorDraw2() reprojects that picture onto the glass through a camera-space texture matrix, so
## the glass ends up showing what the camera already sees at that very spot -- a screen-space
## sample, which is what the shader takes. EvtTexRenderCamTrans (r120.cpp:560) switches it on for
## obm3010f in cuts 0, 2 and 6 only, hence the optional per-cut track.
func _build_texrender(root: Node3D, a: Animation, ev: Dictionary, opts: Dictionary) -> void:
	if a == null or not bool(opts.get("texrender", false)):
		return
	var model := String(opts.get("texrender_model", "obm3010f"))
	var node := _find_named(root, model)
	if node == null:
		errors.append("texrender: no model named '%s'" % model)
		return
	var sh: Shader = load("res://re4/TexRenderMirror.gdshader")
	if sh == null:
		errors.append("texrender: TexRenderMirror.gdshader did not load")
		return
	var blend := float(opts.get("texrender_blend", 0.4))
	var meshes: Array = []
	_gather_meshes(node, meshes)
	if meshes.is_empty():
		errors.append("texrender: '%s' has no MeshInstance3D" % model)
		return
	for mi in meshes:
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("blend_amount", blend)
		sm.set_shader_parameter("mirror", 1.0)
		mi.material_override = sm
	var raw := String(opts.get("texrender_cuts", ""))
	if raw.is_empty():
		return
	var on := {}
	for p in raw.split(",", false):
		on[int(String(p).strip_edges())] = true
	for mi in meshes:
		var ti := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(ti, String(root.get_path_to(mi)) + ":material_override:shader_parameter/mirror")
		a.track_set_interpolation_type(ti, Animation.INTERPOLATION_NEAREST)
		var t := 0.0
		for i in ev.cuts.size():
			var dur := float(int(ev.cuts[i].get("frames", 0))) / fps
			var v := 1.0 if on.has(i) else 0.0
			a.track_insert_key(ti, t, v)
			a.track_insert_key(ti, maxf(t, t + dur - 0.001), v)
			t += dur


static func _find_named(n: Node, nm: String) -> Node:
	if String(n.name) == nm:
		return n
	for c in n.get_children():
		var r := _find_named(c, nm)
		if r != null:
			return r
	return null


static func _gather_meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_gather_meshes(c, out)
