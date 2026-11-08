@tool
class_name Re4External
extends RefCounted
## Event bins that are not stored inside the .evd, and the rest of a character's models.
##
## An event names some of its bins itself (packet SetOm / SetParts), but the parts a character is
## built from are picked by that character's own set-up code, not by the event:
##
##  * cPlLeon::setModel (game/pl_leon.cpp) hangs head, hair, eyes, costume and both hands on the
##    body; Event::ExeBeginEvt (event.cpp:1502-1510) registers the body as PL_ARC 4 and the rest of
##    Leon's files out of the player archive;
##  * em10ModelInit (em10/em10.cpp, Em10Set type 0) does the same for the village Ganado:
##    em10HeadSet(0) adds the head, em10HandSet(0) both hands.
##
## tools/motion/character.py carries the same table read off those functions (LEON, GANADO_VILLAGE)
## and is what the numbers below are checked against. Entry indices are the archive's, i.e. the
## game's PL_ARC number minus ARC_INDEX_BASE (4). A `.drs` keeps no names, only a record table.

const Parser := preload("res://re4/RE4BinaryParser.gd")

const BASE := 4

## Event bin name -> [archive path relative to the event, entry index].
const MAP := {
	"em/pl00/pl000a.bin": ["em/pl00.drs", 0],     # PL_ARC 4     body        (ExeBeginEvt)
	"em/pl00/pl000a.tpl": ["em/pl00.drs", 1],     # PL_ARC 5     body palette
	"em/pl00/pl000d.bin": ["em/pl00.drs", 5],     # PL_ARC 9     eyes
	"em/pl00/pl000b.tpl": ["em/pl00.drs", 3],     # PL_ARC 7     head palette
	"em/pl00/pl000e.bin": ["em/pl00.drs", 6],     # PL_ARC 0xA   costume
	"em/pl00/pl000l.bin": ["em/pl00.drs", 12],    # PL_ARC 0x10
	"em/em10/em1000.bin": ["em/em10.drs", 440],   # ARC 0x1BC    body        (em10ModelInit, type 0)
	"em/em10/em1000.tpl": ["em/em10.drs", 441],   # ARC 0x1BD    body palette
}

## Character stem (the folder under em/) -> the models its set-up code draws, as
## [archive, bin entry, tpl entry, role]. Entry = PL_ARC index - 4, and the roles are the members
## cPlLeon::setModel (pl_leon.cpp:71-139) hands them to: PL_ARC 0xD (entry 9) is *not* the face, it
## is Body->m_pKnife ("face" was a mislabel inherited from tools/motion/character.py); PL_ARC 8
## (entry 4) is m_pFace + pHeadData, PL_ARC 6 (entry 2) is m_pHead, PL_ARC 9 (entry 5) is m_pHair
## (with be_flag 0x40 set). The knife is hung on the skeleton and then hidden by setKnife(false).
const CHARS := {
	"pl00": {"dir": "em/pl00.drs", "parts": [
		[0, 1, "body"], [6, 1, "costume"], [9, 1, "knife"], [4, 3, "face"],
		[2, 3, "head"], [5, 3, "hair"], [14, 13, "right hand"], [16, 13, "left hand"]]},
	"em10": {"dir": "em/em10.drs", "parts": [
		[440, 441, "body"], [442, 441, "head"],
		[444, 441, "right hand"], [449, 441, "left hand"]]},
}

var root_dir: String
var errors: Array = []
var _archives := {}


func _init(dir: String) -> void:
	root_dir = dir


## The entries of `rel`: looked for next to the event and one directory up, because an .evd sits in
## `Evd/` and the character archives in `em/` beside it.
func archive(rel: String) -> Array:
	if _archives.has(rel):
		return _archives[rel]
	var entries: Array = []
	var up: String = root_dir.path_join("..").simplify_path()
	for cand in [root_dir.path_join(rel), up.path_join(rel)]:
		var c: Dictionary = Parser.open_container(cand)
		if c.get("ok", false):
			entries = c.get("entries", [])
			break
		var e := String(c.get("error", ""))
		if e != "" and not errors.has(e):
			errors.append(e)
	_archives[rel] = entries
	return entries


func has_bin(name: String) -> bool:
	return MAP.has(name)


## {"archive": relative path, "entry": index} of an event bin name, or {} when it is unknown.
func lookup(name: String) -> Dictionary:
	if not MAP.has(name):
		return {}
	var m: Array = MAP[name]
	return {"archive": String(m[0]), "entry": int(m[1])}


## The character a bin belongs to, from its path ("em/pl00/pl000a.bin" -> "pl00"), or "".
static func stem(name: String) -> String:
	var p := name.replace("\\", "/")
	var bits := p.split("/", false)
	return String(bits[1]) if bits.size() >= 3 and String(bits[0]) == "em" else ""


## The entry of a character's body inside its archive, or -1 when the stem is not a character.
static func body_entry(stem_name: String) -> int:
	return int(CHARS[stem_name]["parts"][0][0]) if CHARS.has(stem_name) else -1


## True when `entry` of this stem's archive is the body, i.e. the model the set-up table hangs
## head, hair, eyes and hands on. A weapon or a prop in the same folder is not.
static func is_body(stem_name: String, entry: int) -> bool:
	return entry >= 0 and entry == body_entry(stem_name)


## The parts of a character's set-up code: [{archive, bin, tpl, role}], empty when unknown.
static func parts_of(stem_name: String) -> Array:
	if not CHARS.has(stem_name):
		return []
	var ch: Dictionary = CHARS[stem_name]
	var out: Array = []
	for p in ch["parts"]:
		out.append({"archive": String(ch["dir"]), "bin": int(p[0]), "tpl": int(p[1]),
				"role": String(p[2])})
	return out


## The bytes of a named event bin, or an empty array when the name is unknown or the archive
## is not next to the event.
func read(name: String) -> PackedByteArray:
	var l := lookup(name)
	return read_entry(String(l["archive"]), int(l["entry"])) if not l.is_empty() else PackedByteArray()


func read_entry(rel: String, idx: int) -> PackedByteArray:
	var entries := archive(rel)
	if idx < 0 or idx >= entries.size():
		return PackedByteArray()
	return (entries[idx].data as PackedByteArray)


## Which archive and entry a name maps to, for the logs.
func source(name: String) -> String:
	var l := lookup(name)
	return "%s[%d]" % [String(l["archive"]), int(l["entry"])] if not l.is_empty() else ""
