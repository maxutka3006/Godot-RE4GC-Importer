extends SceneTree
## r120 carries no BLK, so the room has to come from the SMD entries the .das does carry.
## Nothing here is typed: the previous probe died on a cast before printing a single count.

const RS = preload("res://re4/Re4Stage.gd")
const SL = preload("res://re4/StageLoader.gd")
const P = preload("res://re4/RE4BinaryParser.gd")

const ROOM := "/home/user/workspace/re4data/St1/r120.das"


func _initialize() -> void:
	_run()
	quit()


func _run() -> void:
	var st = SL.load_stage(ROOM)
	print("E ok=", st.get("ok", false), " room=", st.get("room", "?"))
	print("E blocks=", (st.get("blocks") as Array).size())
	var com = st.get("common_smd")
	print("E common is_dict=", com is Dictionary, " is_arr=", com is Array, " type=", typeof(com))
	if com is Dictionary:
		print("E com keys=", (com as Dictionary).keys())
	elif com is Array:
		print("E com arr size=", (com as Array).size())
		for i in mini((com as Array).size(), 4):
			var d = com[i]
			if d is Dictionary:
				print("E  [", i, "] keys=", (d as Dictionary).keys())

	var c = P.open_container(ROOM)
	print("E container ok=", c.get("ok", false))
	var n_smd := 0
	for e in c.entries:
		if String(e.tag) != "SMD":
			continue
		var smd = SL.parse_csmd(e.data)
		var bins = smd.get("bins")
		var works = smd.get("works")
		var pal = smd.get("palette")
		print("E smd[", n_smd, "] ok=", smd.get("ok", false),
				" bins=", (bins.size() if bins != null else -1),
				" works=", (works.size() if works != null else -1),
				" pal=", (pal.size() if pal != null else -1),
				" err=", smd.get("error", ""))
		n_smd += 1
	print("E smd total=", n_smd)

	var rr = RS.build(st, {"build_meshes": true, "textures": true, "empty_grey": true,
			"script_models": true, "lights": true, "fog": false, "etc": false,
			"collision": false, "block": -1})
	print("E build ok=", rr.get("ok", false), " err=", rr.get("error", ""))
	print("E stats=", rr.get("stats", {}))
