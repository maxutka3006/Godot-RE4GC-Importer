@tool
class_name Re4Character
extends RefCounted
## Step 6: a rigged character — model + skeleton + motion, the way tools/motion/character.py
## and tools/motion_export.py build it out of the game's own data.
##
## * the Parts records of a ModelData BIN carry a parent and a centre: they are the bones
##   (MakePartsList / setPartsParent in the game), parent 0xFF meaning "hangs on the model";
## * the weight palette names a *part index* for every vertex, so a vertex's bone is its part;
## * a motion (.fcv) drives a subset of those parts, one joint per part index.
##
## build() returns {ok, error, root, skeleton, player, bones, tracks, surfaces}.

const MB = preload("res://re4/MeshBuilder.gd")
const FM = preload("res://re4/FcvMotion.gd")

const NO_PARENT := 0xFF
const MM := 0.001
const FPS := 30.0


static func build(mesh: Dictionary, motion, char_name: String, textures: Array = [],
		opts: Dictionary = {}) -> Dictionary:
	var res := {"ok": false, "error": "", "root": null, "skeleton": null, "player": null,
			"bones": 0, "tracks": 0, "surfaces": 0, "duration": 0.0}
	if not mesh.get("ok", false):
		res.error = "mesh: %s" % mesh.get("error", "not parsed")
		return res

	var root := Node3D.new()
	root.name = char_name
	var skel := Skeleton3D.new()
	skel.name = "Skeleton3D"
	root.add_child(skel)

	# --- bones: one per part record, rest pose = the part centre -------------------------
	var heads: Array = mesh.get("heads", [])
	for i in heads.size():
		skel.add_bone("parts_%03d" % i)
	for i in heads.size():
		var h: Dictionary = heads[i]
		var parent: int = int(h.get("parent", NO_PARENT))
		if parent != NO_PARENT and parent < heads.size() and parent != i:
			skel.set_bone_parent(i, parent)
		var c: Vector3 = h.get("center", Vector3.ZERO)
		# the Parts record stores the centre in millimetres (modelbin.py: "rest translation relative
		# to the parent (mm)"); the mesh is already in metres, so the bone must be too
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, c * MM))
	# Skeleton3D keeps a *pose* apart from the rest, and a freshly added bone poses at zero: without
	# this reset every bone sat on bone 0, which is what collapsed the mesh into a star of lines.
	skel.reset_bone_poses()
	res.bones = skel.get_bone_count()
	# The event motion has no hair channels: the game solves the fringe as a pendulum chain every
	# frame (pl_cloth.cpp testHairSetLeon), so a rig that carries parts 65..85 gets that solver too,
	# otherwise the strands stay frozen in the rest pose.
	var hair_script: Script = load("res://re4/Re4Hair.gd")
	if hair_script != null and use_hair:
		var hair = hair_script.attach(root, skel)
		if hair != null:
			hair.set("gravity_scale", hair_gravity)
			res["hair"] = hair
	# the coat tails are the same kind of prop: parts 86..109 carry the jacket and the game
	# simulates them with PenClothMove3 (pl_cloth.cpp testJacketSetLeon)
	var coat_script: Script = load("res://re4/Re4Coat.gd")
	if coat_script != null and use_coat:
		var coat = coat_script.attach(root, skel)
		if coat != null:
			res["coat"] = coat
	# the holster strap is the third chain of the same kind (parts 29..30, pl_cloth.cpp
	# testHolsterSetLeon); the game runs it only for costume 1, so it stays opt-in
	var holster_script: Script = load("res://re4/Re4Holster.gd")
	if holster_script != null and use_holster:
		var holster = holster_script.attach(root, skel)
		if holster != null:
			res["holster"] = holster

	# --- mesh, skinned to those bones ---------------------------------------------------
	# The bind pose has to be the inverse of the bone's rest transform, which is what
	# Skeleton3D.create_skin_from_rest_transforms() writes. The old identity bind poses shifted
	# every vertex by its bone's rest position on top of the pose, and that is what stretched the
	# limbs: a part whose bone sits at (0.2, 1.1, -0.1) drew its vertices 1.1 m higher again.
	var skin: Skin = skel.create_skin_from_rest_transforms()
	var mi: MeshInstance3D = attach_mesh(root, skin, mesh, textures, "Mesh")
	if mi == null:
		res.error = "mesh: no surfaces"
		root.free()
		return res
	res.surfaces = (mi.mesh as ArrayMesh).get_surface_count()
	res.skin = skin

	# --- animation from the motion ------------------------------------------------------
	skel.owner = root
	mi.owner = root
	if bool(opts.get("animate", true)):
		var player := AnimationPlayer.new()
		player.name = "AnimationPlayer"
		root.add_child(player)
		player.owner = root
		var anim: Animation = animation(motion, char_name, heads.size())
		if anim != null:
			var lib := AnimationLibrary.new()
			lib.add_animation(StringName(char_name), anim)
			player.add_animation_library(StringName("re4"), lib)
			player.autoplay = StringName(char_name)
			res.player = player
			res.tracks = anim.get_track_count()
			res.duration = anim.length
	else:
		# the event drives every character from its own AnimationPlayer, so no second player
		res.duration = float(motion.n_frames) / FPS if motion != null and motion.ok else 0.0

	res.ok = true
	res.root = root
	res.skeleton = skel
	return res


## Adds one more model to a rig, the way cModel::addModel() draws the head, hands, costume and the
## weapon on the body: the bin keeps its own display lists, but its weight palettes name bones of
## the model it hangs on (the head of em10 has all 34 parts and weights up to part 33), so it shares
## that skeleton and that skin instead of getting a rig of its own.
## Morph targets of the event models are correct data but this renderer drops the whole surface
## once a weight is not zero, so the switch lets a caller turn them off and keep the geometry.
static var use_blend_shapes := true
## Face morphs go through Re4Morph.gd on the CPU: two or more engine blend shapes make this
## renderer drop the surface entirely, and Leon's head carries 29 of them.
static var use_cpu_morphs := true
## The fringe is solved on the CPU too (Re4Hair.gd): the event carries no hair channels at all.
static var use_hair := true
## Pull of the fringe solver. The game runs it at 1.0 (Gravity 15 straight down); on this skeleton
## the game's own pull (`Gravity 15.0f` in pl_cloth.cpp); the dial stays exposed in the importer
## UI. The 0.15 default that used to sit here compensated the pinned roots, which are gone.
static var hair_gravity := 1.0
## The coat tails are solved on the CPU as well (Re4Coat.gd): no motion channels for them either.
static var use_coat := true
## The holster strap (Re4Holster.gd) is off by default: testHolsterSetLeon returns unless
## pl_costume == 1, and every story cutscene here plays Leon in the jacket costume.
static var use_holster := false


static func attach_mesh(root: Node3D, skin: Skin, mesh: Dictionary, textures: Array,
		node_name: String) -> MeshInstance3D:
	var mats: Array = []
	# A part that also names a specular sheet is the glass of a car window. On that model every pane
	# shares its depth with a light grime sheet (r120: glass s26-s31/s48-s57, grime s32-s47), and the
	# two 0.60 coats compose to 0.84 - the milky window of the first cut, 103 against the console
	# frame's 71. There the glass is shown by the tint alone, so on a model that carries glass the
	# bright veil stays in the mesh but draws nothing.
	var has_glass := false
	for p in mesh.get("parts", []):
		if int((p as Dictionary).get("spec_tex", 255)) != 255:
			has_glass = true
			break
	for i in mesh.get("parts", []).size():
		var tex_id: int = int(mesh.parts[i].get("tex_id", -1))
		var tex: Texture2D = textures[tex_id] if tex_id >= 0 and tex_id < textures.size() else null
		var atex_id: int = int(mesh.parts[i].get("alpha_tex", -1))
		var atex: Texture2D = textures[atex_id] if atex_id >= 0 and atex_id < textures.size() else null
		var part: Dictionary = mesh.parts[i]
		var is_glass: bool = int(part.get("spec_tex", 255)) != 255
		if has_glass and not is_glass and MB.is_bright_veil(tex, atex):
			mats.append(MB.invisible_material())
			continue
		# where both coats still reach a pane the tint is drawn last
		var pri: int = 2 if is_glass else 1
		mats.append(MB.material_for(tex, int(part.get("flags", 0)), MB.CULL_BACK_MODE, atex,
				Color.WHITE, int(part.get("alpha_ref", 0)), pri))
	# A model the game hangs on body parts (Leon's hands: two parts, attach 9/10 and 15/16) keeps
	# its own weight palette: the fingers are blended across several bones there, and seating a
	# whole part on one bone splayed them off the palm. Only a model without a palette at all is
	# rigid, and then every part follows the bone named by its own attach number
	# (cModel::addModel seats each part on the parent's parts list).
	var rigid: Array = []
	var heads: Array = mesh.get("heads", [])
	if (mesh.get("weights", []) as Array).is_empty() and heads.size() == mesh.parts.size():
		for i in mesh.parts.size():
			var h := int(heads[i].get("parts_no", -1))
			rigid.append(h if h >= mesh.parts.size() else -1)
	var am: ArrayMesh = MB.to_array_mesh(mesh, {"bones": true, "materials": mats, "rigid": rigid,
			"blend_shapes": use_blend_shapes, "cpu_morphs": use_cpu_morphs})
	if am == null or am.get_surface_count() == 0:
		return null
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = am
	mi.skin = skin
	root.add_child(mi)
	mi.skeleton = mi.get_path_to(root.get_node("Skeleton3D"))
	var morph: Array = am.get_meta("morph", [])
	if use_cpu_morphs and not morph.is_empty():
		mi.set_script(load("res://re4/Re4Morph.gd"))
		mi.setup(morph)
	return mi


## A node that follows one bone of a rig: the game hangs a weapon on a parts index
## (EvtPos.flag bit30 -> OyaSetObj18(m, oya, partsNo), event.cpp:1128).
static func bone_node(skel: Skeleton3D, part: int, node_name: String) -> BoneAttachment3D:
	var b := BoneAttachment3D.new()
	b.name = node_name
	b.bone_name = StringName("parts_%03d" % part)
	skel.add_child(b)
	return b


## The motion as an Animation on the skeleton: per-frame quaternion and position keys baked
## through the game's own hermite (FcvMotion.sample_vec). IK targets are skipped — their `pos`
## keys are model-space goals, not bone translations.
static func animation(motion, anim_name: String = "motion", bone_count: int = 0) -> Animation:
	if motion == null or not motion.ok:
		return null
	if motion.is_empty or motion.is_camera:
		return null
	var anim := Animation.new()
	anim.resource_name = anim_name
	var fps: float = FPS
	var n: int = int(motion.n_frames)
	var joints: Array = motion.joints
	var rot_tracks := {}
	var pos_tracks := {}
	for j in joints.size():
		if motion.is_ik(j):
			continue
		var part: int = int(joints[j].get("parts", -1))
		if part < 0 or (bone_count > 0 and part >= bone_count):
			continue
		# A bone is not a node property: Skeleton3D keeps the pose as `bones/<i>/rotation`,
		# `bones/<i>/position` and `bones/<i>/scale` (skeleton_3d.cpp), and a track aimed at the
		# bone's name resolves to nothing (probe: hit=0, miss=90, pose unchanged at every seek).
		var path_rot := NodePath("Skeleton3D:bones/%d/rotation" % part)
		var path_pos := NodePath("Skeleton3D:bones/%d/position" % part)
		var kind: String = motion.target(j)
		if kind == "rot":
			if not rot_tracks.has(part):
				# TYPE_ROTATION_3D is for a Node3D's own rotation and writes nothing into a bone
				# (minimal probe, no importer: a 0.5 rad key leaves the pose at identity), while a
				# plain VALUE track on the same Quaternion applies exactly — 28.6° for that key
				var t: int = anim.add_track(Animation.TYPE_VALUE)
				anim.track_set_path(t, path_rot)
				rot_tracks[part] = t
			var t_rot: int = int(rot_tracks[part])
			for f in n:
				var ang: Vector3 = motion.sample_vec(j, float(f))
				var q: Quaternion = FM.rot_matrix(ang).get_rotation_quaternion()
				anim.track_insert_key(t_rot, float(f) / fps, q)
		if kind == "pos" or kind == "root":
			if not pos_tracks.has(part):
				# same reason as the rotation: a bone offset is a plain Vector3 value, not a
				# Node3D translation channel (TYPE_POSITION_3D also left the pose untouched)
				var t: int = anim.add_track(Animation.TYPE_VALUE)
				anim.track_set_path(t, path_pos)
				pos_tracks[part] = t
			var t_pos: int = int(pos_tracks[part])
			for f in n:
				var p: Vector3 = motion.sample_vec(j, float(f)) * MM
				anim.track_insert_key(t_pos, float(f) / fps, p)
	anim.length = float(n - 1) / fps if n > 1 else 1.0 / fps
	return anim


## Inserts the keys of `motion` for frames [f_first, f_last] into `a`, on the bones under `prefix`
## ("Characters/em1000/Skeleton3D"), with frame `f_first` landing at `t_at_first`. The event builds
## its per-cut tracks and its whole-event track through this one function, so a cut and the full
## timeline cannot drift apart. Returns the number of tracks it touched.
static func add_motion(a: Animation, motion, prefix: String, f_first: int, f_last: int,
		t_at_first: float, fps: float = FPS, tracks: Dictionary = {}) -> int:
	if motion == null or not motion.ok or motion.is_empty or motion.is_camera:
		return 0
	var n: int = int(motion.n_frames)
	var lo: int = maxi(f_first, 0)
	var hi: int = mini(f_last, n - 1)
	if hi < lo:
		return 0
	var joints: Array = motion.joints
	# the event clears every model motion at the start of a cut (Event::MotClear) and starts a new
	# one from the cut's own file, so one character owns a key block per cut: the caller hands the
	# same dictionaries back, and every block lands on the same track instead of a stack of copies
	var rot_tracks: Dictionary = tracks.get("rot", {})
	var pos_tracks: Dictionary = tracks.get("pos", {})
	tracks["rot"] = rot_tracks
	tracks["pos"] = pos_tracks
	for j in joints.size():
		if motion.is_ik(j):
			continue
		var part: int = int(joints[j].get("parts", -1))
		if part < 0:
			continue
		# the same split as animation(): a bone is not a property, `bones/<i>/rotation` is
		var path_rot := NodePath("%s:bones/%d/rotation" % [prefix, part])
		var path_pos := NodePath("%s:bones/%d/position" % [prefix, part])
		var kind: String = motion.target(j)
		if kind == "rot":
			if not rot_tracks.has(part):
				# VALUE, not ROTATION_3D: a bone property ignores the Node3D rotation channel
				var t: int = a.add_track(Animation.TYPE_VALUE)
				a.track_set_path(t, path_rot)
				rot_tracks[part] = t
			var t_rot: int = int(rot_tracks[part])
			for f in range(lo, hi + 1):
				var ang: Vector3 = motion.sample_vec(j, float(f))
				a.track_insert_key(t_rot, t_at_first + float(f - lo) / fps,
						FM.rot_matrix(ang).get_rotation_quaternion())
		elif kind == "pos":
			# The root part's translation *is* the model matrix: `add_model_matrix_motion` puts it on
			# the character node, shifted by this bone's rest, which sits 1.14 m above the model
			# origin. Writing the absolute value into bone 0 as well pulled the hips down to the
			# skeleton origin and the body sank exactly that far through the floor (render).
			if part == 0:
				continue
			# The packet stores *absolute* model millimetres while a bone offset is relative to its
			# parent: the first frame becomes the origin, as add_root_motion() does for the root.
			if not pos_tracks.has(part):
				var t_pos: int = a.add_track(Animation.TYPE_VALUE)
				a.track_set_path(t_pos, path_pos)
				pos_tracks[part] = t_pos
			var tp: int = int(pos_tracks[part])
			# Absolute, not a walk from the first frame: these bones are added without a rest, so a
			# delta leaves every part where the skeleton origin is. The r120 car showed it plainly -
			# its wheels and rear door are joints 4/5..4/14, and all four wheels landed in one heap
			# in the middle of the model. `animation()` has always written the absolute value.
			for f in range(lo, hi + 1):
				a.track_insert_key(tp, t_at_first + float(f - lo) / fps,
						motion.sample_vec(j, float(f)) * MM)
		# kind 1 / 0x40 (root pos / root rot) are the model's own place in the event, not a bone
		# offset: they go on the character node through add_root_motion(), the way gltf.py puts
		# them on the model node (motion_export.py: world = RotMatrix(root_rot) * parts + root_pos)
	# A motion file may start later than the cut does — r100s03 gives the Ganado his first bone
	# key at 1.50 s — and without a key at the cut start the rig shows its rest pose and then
	# snaps into the motion, which reads as a teleport. Hold the first sample back to the start.
	for dict in [pos_tracks, rot_tracks]:
		for part in dict:
			var tk: int = int(dict[part])
			if a.track_get_key_count(tk) == 0:
				continue
			if a.track_get_key_time(tk, 0) > t_at_first + 0.0001:
				a.track_insert_key(tk, t_at_first, a.track_get_key_value(tk, 0))
	return rot_tracks.size() + pos_tracks.size()


## Puts the motion's root translate/rotate on the character *node* (gltf.py: "node 0: the model"),
## which is where the game keeps it: CameraMotion/ModelMotion write the model matrix, not a bone.
static func add_root_motion(a: Animation, motion, node_path: String, f_first: int, f_last: int,
		t_at_first: float, fps: float = FPS, offset: Vector3 = Vector3.ZERO,
		tracks: Dictionary = {}) -> int:
	if motion == null or not motion.ok or motion.is_camera:
		return 0
	var j_pos := -1
	var j_rot := -1
	for i in motion.joints.size():
		var kind: int = int(motion.joints[i].kind)
		if kind == 1:
			j_pos = i
		elif kind & 0x40:
			j_rot = i
	if j_pos < 0 and j_rot < 0:
		return 0
	var n: int = int(motion.n_frames)
	var lo: int = maxi(f_first, 0)
	var hi: int = mini(f_last, n - 1)
	if hi < lo:
		return 0
	var made := 0
	if j_pos >= 0:
		var tp: int = int(tracks.get("pos", -1))
		if tp < 0:
			tp = a.add_track(Animation.TYPE_POSITION_3D)
			a.track_set_path(tp, NodePath(node_path + ":position"))
			a.track_set_interpolation_type(tp, Animation.INTERPOLATION_LINEAR)
			tracks["pos"] = tp
		# A packet stores *absolute* world millimetres and a position track *sets* the node's place,
		# so the value has to be the spot the node already stands on plus the walk from there: the
		# first frame becomes the origin and `offset` is the parent-space place (the event anchor).
		# Without it the model jumped to the world origin the moment the track applied.
		var p0: Vector3 = motion.sample_vec(j_pos, float(lo)) * MM
		for f in range(lo, hi + 1):
			a.position_track_insert_key(tp, t_at_first + float(f - lo) / fps,
					offset + motion.sample_vec(j_pos, float(f)) * MM - p0)
		made += 1
	if j_rot >= 0:
		var ri: int = int(tracks.get("rot", -1))
		if ri < 0:
			ri = a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(ri, NodePath(node_path + ":quaternion"))
			a.track_set_interpolation_type(ri, Animation.INTERPOLATION_LINEAR)
			tracks["rot"] = ri
		for f in range(lo, hi + 1):
			a.rotation_track_insert_key(ri, t_at_first + float(f - lo) / fps,
					FM.rot_matrix(motion.sample_vec(j_rot, float(f))).get_rotation_quaternion())
		made += 1
	return made


## Where the model stands: joint 0 of kind 4 on part 0 is the model matrix itself, in absolute
## millimetres, and it moves through a cut (r100s03: Leon walks 2.2 m towards the camera during the
## second cut, 0.92 m in the first). Two other paths already exist and neither carries this: kind 1
## (`add_root_motion`) is absent from these packets, and bone 0 (`add_motion`) cannot take an
## absolute value, its rest sits 1.14 m above the model origin. So the value goes on the character
## node, shifted by that rest, and the node keeps meaning "model origin at the feet".
static func add_model_matrix_motion(a: Animation, motion, node_path: String, f_first: int,
		f_last: int, t_at_first: float, fps: float = FPS, rest0: Vector3 = Vector3.ZERO,
		tracks: Dictionary = {}) -> int:
	if motion == null or not motion.ok or motion.is_camera:
		return 0
	var j := -1
	for i in motion.joints.size():
		if int(motion.joints[i].kind) == 4 and int(motion.joints[i].get("parts", -1)) == 0:
			j = i
			break
	if j < 0:
		return 0
	var lo: int = maxi(f_first, 0)
	var hi: int = mini(f_last, int(motion.n_frames) - 1)
	if hi < lo:
		return 0
	# the same track `add_root_motion` owns: one path per node, never two tracks over it
	var t: int = int(tracks.get("pos", -1))
	if t < 0:
		t = a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(t, NodePath(node_path + ":position"))
		a.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
		tracks["pos"] = t
	for f in range(lo, hi + 1):
		a.position_track_insert_key(t, t_at_first + float(f - lo) / fps,
				motion.sample_vec(j, float(f)) * MM - rest0)
	return 1


## The model matrix of a cut's motion, or a zero vector when the packet has none.
static func model_matrix_at(motion, f: int) -> Vector3:
	if motion == null or not motion.ok or motion.is_camera:
		return Vector3.ZERO
	for i in motion.joints.size():
		if int(motion.joints[i].kind) == 4 and int(motion.joints[i].get("parts", -1)) == 0:
			return motion.sample_vec(i, float(f)) * MM
	return Vector3.ZERO


## The end of the last key of an Animation, so the player never stops before the motion does.
static func res_duration(anim: Animation) -> float:
	var end := 0.0
	for t in anim.get_track_count():
		var n := anim.track_get_key_count(t)
		if n > 0:
			end = maxf(end, anim.track_get_key_time(t, n - 1))
	return end
