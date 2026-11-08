extends SceneTree

# Loads every .gd and forces a compile: load() alone only reads, so a script with a type
# error comes back non-null. reload() actually parses, which is what the editor does on
# first open and what we must match.
func _check(p: String) -> String:
	var s = load(p)
	if s == null:
		return "load_null"
	if s is GDScript:
		if not s.can_instantiate():
			return "cannot_instantiate"
		var err: int = s.reload()
		if err != OK:
			return "reload=%d" % err
	return ""

func _initialize() -> void:
	var me := ""
	var sc = get_script()
	if sc is Script:
		me = sc.resource_path
	var bad: Array = []
	var n := 0
	var stack: Array = ["res://"]
	while not stack.is_empty():
		var dir: String = stack.pop_back()
		var d := DirAccess.open(dir)
		if d == null:
			continue
		d.list_dir_begin()
		var nm := d.get_next()
		while nm != "":
			if nm.begins_with("."):
				nm = d.get_next()
				continue
			var p := dir.path_join(nm)
			if d.current_is_dir():
				if nm != "imported":
					stack.append(p)
			elif nm.ends_with(".gd"):
				n += 1
				if p == me:
					nm = d.get_next()
					continue
				var why := _check(p)
				if why != "":
					bad.append("%s (%s)" % [p, why])
			nm = d.get_next()
		d.list_dir_end()
	print("SCAN total=%d bad=%d" % [n, bad.size()])
	for b in bad:
		print("BAD ", b)
	quit(0 if bad.is_empty() else 1)
