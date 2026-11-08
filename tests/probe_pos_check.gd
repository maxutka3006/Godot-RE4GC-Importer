extends SceneTree
## Where the children of the written scene actually stand: local position, global position and the
## AABB centre, so a grid that comes out flat can be traced to the file or to the reading of it.
const SRC := "/home/user/workspace/frames/modelall/em10_all.tscn"


func _initialize() -> void:
	var ps: PackedScene = ResourceLoader.load(SRC)
	var root: Node3D = ps.instantiate()
	var n := 0
	for c in root.get_children():
		if c is MeshInstance3D and n < 6:
			var m := c as MeshInstance3D
			var b: AABB = m.get_aabb()
			print("Q %s local=%s global=%s aabb_c=%s" % [m.name, str(m.position), str(m.global_position),
					str(b.get_center())])
			n += 1
	print("Q children=%d root_pos=%s" % [root.get_child_count(), str(root.position)])
	get_root().add_child(root)
	n = 0
	for c in root.get_children():
		if c is MeshInstance3D and n < 6:
			var m2 := c as MeshInstance3D
			print("Q in-tree %s global=%s" % [m2.name, str(m2.global_position)])
			n += 1
	quit()
