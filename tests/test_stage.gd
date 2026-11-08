extends SceneTree
## Step 2: StageLoader against the real room r100.

const S = preload("res://re4/StageLoader.gd")
const DATA := "/home/user/workspace/re4data"


func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var stage: Dictionary = S.load_stage(DATA + "/St1/r100.das")
	print("ok=", stage["ok"], " room=", stage["room"], " error=[", stage["error"], "]")
	var blk: Dictionary = stage["blk"]
	print("BLK: version=", blk.get("version", 0), " blocks=", blk.get("n_block", 0),
			" areas=", blk.get("n_area", 0), " links=", blk.get("n_connect", 0),
			" tables @", blk.get("offset_link", 0), "/", blk.get("offset_area", 0),
			"/", blk.get("offset_connect", 0))
	var exists := 0
	for l in blk.get("links", []):
		if l["exists"]:
			exists += 1
	print("  blocks with the exists flag: ", exists)
	if blk.get("links", []).size() > 0:
		print("  link[0]: neighbours ", blk["links"][0]["link"])
	for a in blk.get("areas", []):
		print("  area %d: type %d, be_flag %d, floor %.1f, height %.1f, radius %.1f, quad %s, box %s, pri %d, area_no %d" \
				% [int(a["tag"]) & 3, a["type"], a["be_flag"], a["floor"], a["height"], a["radius"],
				str(a.get("quad", "-")), str(a.get("box", "-")), a["pri"], a["area_no"]])
	if blk.get("connects", []).size() > 0:
		var c: Dictionary = blk["connects"][0]
		print("  link 0: block ", c["block_no"], " mram=", c["mram"], " aram=", c["aram"])

	var common: Dictionary = stage["common_smd"]
	if not common.is_empty():
		var good := 0
		for b in common.get("bins", []):
			if b["ok"]:
				good += 1
		print("common SMD out of the .das: nModel=", common["n_model"], " records=", common["works"].size(),
				" groups=", common["groups"], " bin=", common["n_bin"], " (", good,
				" parsed), tpl=", common["n_tpl"], " motion=", common["n_motion"])
		for w in common.get("warnings", []):
			print("    note on the common SMD: ", w)

	for line in S.describe(stage):
		print("  ", line)
	for b in stage["blocks"]:
		var smd: Dictionary = b["smd"]
		var bad: Array = []
		for bn in b["bins"]:
			if not bn["ok"]:
				bad.append("%d@%d+%d" % [bn["id"], bn["offset"], bn["size"]])
		if bad.size() > 0:
			print("    did not parse as ModelData: ", ", ".join(bad))
		for w in smd.get("warnings", []):
			print("    note: ", w)

	var root: Node3D = S.build_scene(stage)
	var stats: Dictionary = _count(root)
	print("scene: ", root.get_child_count(), " blocks, ", stats["markers"], " markers (",
			stats["common"], " take their bin from the common SMD, of them ", stats["common_ok"],
			" with a live BIN), ", Time.get_ticks_msec() - t0, " ms from start")
	root.free()
	for w in stage["warnings"]:
		print("  note: ", w)
	quit(0)


func _count(n: Node) -> Dictionary:
	var d := {"markers": 0, "common": 0, "common_ok": 0}
	for ch in n.get_children():
		if ch is MeshInstance3D:
			d["markers"] += 1
			if ch.get_meta("from_common", false):
				d["common"] += 1
				if ch.get_meta("common_bin_ok", false):
					d["common_ok"] += 1
		else:
			var sub: Dictionary = _count(ch)
			for k in sub:
				d[k] += sub[k]
	return d
