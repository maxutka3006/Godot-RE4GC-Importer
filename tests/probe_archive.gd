extends SceneTree
## What else lives in a room archive besides the pieces we already build: every entry grouped by
## tag with its size and a couple of labels, plus the header of each SMD. The editor's group list
## has END_BACKGROUND (0xFF), so a backdrop would sit in a group this dump would show.
const P = preload("res://re4/RE4BinaryParser.gd")
const SL = preload("res://re4/StageLoader.gd")

const ROOMS := [
	"/home/user/workspace/re4data/St1/r101.das",
	"/home/user/workspace/re4data/St1/r100.das",
]


func _initialize() -> void:
	for path in ROOMS:
		_dump(path)
	quit()


func _dump(path: String) -> void:
	var das: Dictionary = P.open_container(path)
	if not das.get("ok", false):
		print("E %s %s" % [path.get_file(), das.get("error", "")])
		return
	var by_tag := {}
	for it in das.get("entries", []):
		var t := str(it.get("tag", ""))
		if not by_tag.has(t):
			by_tag[t] = {"n": 0, "bytes": 0, "labels": []}
		var e: Dictionary = by_tag[t]
		e["n"] += 1
		e["bytes"] += int(it.get("size", 0))
		if e["labels"].size() < 3:
			e["labels"].append(str(it.get("label", "")))
	print("X %s entries=%d tags=%d" % [path.get_file(), das.get("entries", []).size(), by_tag.size()])
	var names: Array = by_tag.keys()
	names.sort()
	for t in names:
		var e: Dictionary = by_tag[t]
		print("X   %-5s n=%-3d bytes=%-8d %s" % [str(t), int(e["n"]), int(e["bytes"]),
				", ".join(e["labels"])])
	# each SMD says whether it carries the group table and how many works each group adds
	for it in das.get("entries", []):
		if str(it.get("tag", "")) != "SMD":
			continue
		var smd: Dictionary = SL.parse_csmd(it["data"])
		if not smd.get("ok", false):
			print("X   smd %s error=%s" % [str(it.get("label", "")), smd.get("error", "")])
			continue
		print("X   smd %-14s ver=%d flag=0x%02x n_model=%d groups=%s works=%d" % [
				str(it.get("label", "")), int(smd.get("version", 0)), int(smd.get("flag", 0)),
				int(smd.get("n_model", 0)), str(smd.get("groups", [])),
				(smd.get("works", []) as Array).size()])
