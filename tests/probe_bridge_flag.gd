extends SceneTree
## The five bridge works that survive the area filter are Block01/w090..w092, Block02/w040 and
## BlockDAS04/w006. The game spawns a work only when its SMX be_flag allows it, so dump every
## record that carries one of those work numbers and see which flags they hold.

const SL = preload("res://re4/StageLoader.gd")
const PATH := "/home/user/workspace/re4data/St1/r100.das"
const WANT := [6, 40, 90, 91, 92]


func _initialize() -> void:
	var st: Dictionary = SL.load_stage(PATH, {"blocks": true})
	print("F ok=%s" % str(st.get("ok", false)))
	var smx: Dictionary = st.get("smx", {})
	var w: Dictionary = smx.get("works", {})
	var ks: Array = w.keys()
	print("F smx works n=%d keys=%s" % [w.size(), str(ks.slice(0, mini(6, ks.size())))])
	for i in range(mini(2, ks.size())):
		print("F smx sample k=%s v=%s" % [str(ks[i]), str(w[ks[i]])])
	for i in range(mini(1, st.get("blocks", []).size())):
		var b0: Dictionary = st["blocks"][i]
		var ws0: Array = b0.get("works", [])
		if not ws0.is_empty():
			print("F block work sample keys=%s" % str((ws0[0] as Dictionary).keys()))
			print("F block work sample v=%s" % str(ws0[0]))
	for i in range(st.get("blocks", []).size()):
		var b: Dictionary = st["blocks"][i]
		for rec in b.get("works", []):
			var hit := false
			for k in (rec as Dictionary).keys():
				var v = rec[k]
				if v is int and WANT.has(int(v)):
					hit = true
					break
			if hit:
				print("F b=%d %s" % [i, str(rec)])
	print("F done")
	quit()
