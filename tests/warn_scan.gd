extends SceneTree
## Loads every GDScript of the project once, so the analyzer reports the warnings of every script in
## one run. It only works with a project whose warning codes are raised to "error" in
## project.godot: the engine then prints each hit with its file and line, which is the list the
## editor shows in the Script tab. This script itself is warning-clean on purpose: with every code
## escalated, a `:=` of its own would stop the walk before the first file.

var _total: int = 0
var _failed: int = 0


func _initialize() -> void:
	var files: Array = []
	_collect("res://", files)
	files.sort()
	var t0: int = Time.get_ticks_msec()
	for f: String in files:
		_total += 1
		if ResourceLoader.load(f, "GDScript", ResourceLoader.CACHE_MODE_IGNORE) == null:
			_failed += 1
	print("WALKED ", _total, " FAILED ", _failed, " MS ", Time.get_ticks_msec() - t0)
	quit()


func _collect(path: String, out: Array) -> void:
	var d: DirAccess = DirAccess.open(path)
	if d == null:
		return
	if d.list_dir_begin() != OK:
		return
	var n: String = d.get_next()
	while n != "":
		var p: String = path.path_join(n)
		if d.current_is_dir():
			if n != ".godot" and n != "imported" and n != "out" and n != "frames":
				_collect(p, out)
		elif n.ends_with(".gd"):
			# Loading the script that is running frees it under the SceneTree and the process dies:
			# the first attempt crashed here, so the scanner keeps itself out of its own list.
			if not p.ends_with("tests/warn_scan.gd"):
				out.append(p)
		n = d.get_next()
	d.list_dir_end()
