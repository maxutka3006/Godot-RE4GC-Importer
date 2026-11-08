extends SceneTree
## What the SMX tail holds in the two rooms we have: modes, texture speeds and specular, straight from
## the record, without building a single mesh.
const SL = preload("res://re4/StageLoader.gd")
const ROOMS := ["/home/user/workspace/re4data/St1/r101.das", "/home/user/workspace/re4data/St1/r100.das"]


func _initialize() -> void:
	for p in ROOMS:
		var st: Dictionary = SL.load_stage(p)
		var smx: Dictionary = st.get("smx", {})
		var works: Dictionary = smx.get("works", {})
		var modes := {}
		var moving := 0
		var spec := 0
		for k in works:
			var w: Dictionary = works[k]
			var id: int = int(w.get("id", 0))
			modes[id] = int(modes.get(id, 0)) + 1
			var u: float = float(w.get("tex_u", 0.0))
			var v: float = float(w.get("tex_v", 0.0))
			if absf(u) > 0.0001 or absf(v) > 0.0001:
				moving += 1
				print("T %s work_no=%d u=%.3f v=%.3f" % [p.get_file(), int(k), u, v])
			if int(w.get("spec", 0)) != 0:
				spec += 1
		print("S %s ok=%s records=%d modes=%s moving=%d spec=%d" % [p.get_file(),
				str(smx.get("ok", false)), works.size(), str(modes), moving, spec])
	quit()
