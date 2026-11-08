@tool
extends RefCounted
## The game's screen filters: src/game/filter.cpp dispatches 00..0b and filter01.cpp is the depth of
## field. An event can drive it with a Focus packet, but r100s03 carries none (its packets are ids
## 0, 3, 4, 6, 11, 14, 15, 26..28, 32), so the focus comes from the light environment a cut loads
## with packet 0x0e: Event::ExePacket_Lit (event.cpp:1284) swaps the whole cLit in with
## LightMgr.roomLitSet, and Filter01Trans reads cLightEnv::FocusZ / FocusLevel / FocusMode of the
## active set every frame (filter01.cpp:60-69).

const P := preload("res://re4/RE4BinaryParser.gd")

const ZNEAR := 100.0      # main.cpp:380
const ZFAR := 1000000.0   # main.cpp:381
## filter01.cpp:29 — diagonal shift in pixels per blur level, on the 640x448 buffer.
const LEVEL_PX := [0.0, 0.6, 1.5, 2.6, 1.5, 1.6, 1.6, 2.5, 2.6, 4.5, 6.6]


## Filter01SetParam_CamZ packs a camera-space distance into a 16-bit screen z:
##   zv = -(ZFAR * ZNEAR) * inv + (-ZNEAR * inv) * camz,  z = ((1 / -camz) * zv + 1) * 65535
## which inverts to  d = k * ZFAR / (1 + k - z / 65535),  k = ZNEAR / (ZFAR - ZNEAR).
static func screen_z_to_metres(z: int) -> float:
	if z <= 0 or z >= 65535:
		return 0.0
	var k: float = ZNEAR / (ZFAR - ZNEAR)
	return k * ZFAR / (1.0 + k - float(z) / 65535.0) * 0.001


## One cLightEnv block (light.h:257): 0x104 bytes, the focus fields at 0x28.
static func _env_at(d: PackedByteArray, off: int) -> Dictionary:
	if off <= 0 or off + 0x38 > d.size():
		return {}
	var z: int = (d[off + 0x28] << 24) | (d[off + 0x29] << 16) | (d[off + 0x2A] << 8) | d[off + 0x2B]
	if z >= 0x80000000:
		z -= 0x100000000
	var tune: Array = []
	for i in 3:
		var o: int = off + 0x34 + i * 4
		tune.append(Color8(d[o], d[o + 1], d[o + 2], d[o + 3]))
	return {"z": z, "metres": screen_z_to_metres(z), "flag": d[off + 0x2C],
			"level": d[off + 0x2D], "mode": d[off + 0x2E], "tune_on": d[off + 0x30], "tune": tune}


## The cut environments of a .lit blob: u16 count and version at the head, then the byte offset of
## each cut (light.h:291-296).
static func envs_of_lit(d: PackedByteArray) -> Array:
	var envs: Array = []
	if d.size() < 8:
		return envs
	var n: int = (d[0] << 8) | d[1]
	if n <= 0 or n > 64 or 4 + n * 4 > d.size():
		return envs
	for i in n:
		var o: int = 4 + i * 4
		var off: int = (d[o] << 24) | (d[o + 1] << 16) | (d[o + 2] << 8) | d[o + 3]
		envs.append(_env_at(d, off))
	return envs


## The focus of the cut an event's own .lit starts with (they hold one set each).
static func focus_of_lit(d: PackedByteArray) -> Dictionary:
	var e: Array = envs_of_lit(d)
	return {} if e.is_empty() else (e[0] as Dictionary)


## The light sets of a room archive (chunk LIT). Used as a labelled stand-in while the event's own
## `etc/<evt>_NNN.lit` files are absent: Event::ExePacket_Lit loads those, so the values below are
## the room's own sets and not what the cut plays.
static func room_envs(das_path: String) -> Array:
	var out: Array = []
	if das_path == "" or not FileAccess.file_exists(das_path):
		return out
	var c: Dictionary = P.open_container(das_path)
	for it in c.get("entries", []):
		var e: Dictionary = it
		if str(e.get("tag", "")) != "LIT":
			continue
		var envs: Array = envs_of_lit(e["data"])
		if envs.size() > out.size():
			out = envs
	return out


## r100s03.evd -> the r100.das that sits beside it, in ../St1 or ../../St1.
static func find_room_das(evd_path: String) -> String:
	var stem: String = evd_path.get_file().get_basename()
	if stem.length() < 4:
		return ""
	var room: String = stem.substr(0, 4)
	var dir: String = evd_path.get_base_dir()
	for up in ["", "..", "../.."]:
		var b: String = dir if up == "" else dir.path_join(up).simplify_path()
		for sub in ["", "St1/"]:
			var p: String = b.path_join(sub + room + ".das")
			if FileAccess.file_exists(p):
				return p
	return ""


## CameraAttributesPractical for one cut. Mode 0 blurs what is nearer than the focus and mode 1 what
## is farther (filter01.cpp Filter01Render tests GX compare 6 for near and 3 for far); level 0 is
## "depth of field off" (light.h:264). Godot measures both distances in metres from the camera.
static func attributes_of(info: Dictionary) -> CameraAttributesPractical:
	var a := CameraAttributesPractical.new()
	a.dof_blur_amount = 0.05
	if info.is_empty():
		return a
	var dist: float = float(info.get("metres", 0.0))
	var lv: int = clampi(int(info.get("level", 0)), 0, LEVEL_PX.size() - 1)
	if lv <= 0 or dist <= 0.01:
		return a
	a.dof_blur_amount = clampf(float(LEVEL_PX[lv]) / float(LEVEL_PX[10]), 0.05, 1.0)
	var trans: float = clampf(dist * 0.35, 0.3, 3.0)
	if int(info.get("mode", 1)) == 0:
		a.dof_blur_near_enabled = true
		a.dof_blur_near_distance = dist
		a.dof_blur_near_transition = trans
	else:
		a.dof_blur_far_enabled = true
		a.dof_blur_far_distance = dist
		a.dof_blur_far_transition = trans
	return a
