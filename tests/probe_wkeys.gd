extends SceneTree
func _initialize() -> void:
	var ps: PackedScene = load("res://imported/r100s03_cuts.tscn")
	var sc: Node = ps.instantiate()
	var ap: AnimationPlayer = sc.get_node("AnimationPlayer")
	var a: Animation = ap.get_animation("cuts")
	for i in a.get_track_count():
		var p: String = String(a.track_get_path(i))
		if p.find("wep0200") < 0:
			continue
		var n := a.track_get_key_count(i)
		var out := ""
		for k in n:
			out += "%.2f:%s " % [a.track_get_key_time(i, k), str(a.track_get_key_value(i, k))]
		print("WEAPON ", p, " keys=", n, " ", out)
	quit()
