extends SceneTree
## The animation turns the bones, yet the visible skin stays in the bind pose: is the skinned mesh
## bound to the skeleton that gets animated? Prints the skeleton path of every visible skinned mesh,
## whether it resolves, and where a bone rides compared with the mesh's own box.
const EI = preload("res://re4/EvdImporter.gd")

const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	root.size = Vector2i(320, 200)
	var imp = EI.new()
	imp.fps = 29.97
	imp.unit_scale = 0.001
	var opts := {"characters": true, "face_morphs": false, "hair": true, "coat": false,
			"filters": false, "sound": false, "weapon": true, "holster": false,
			"anchors": {
				"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
				"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}}
	var res: Dictionary = imp.build_event_scene(EVD, opts)
	var node: Node3D = res["root"]
	root.add_child(node)
	var ap: AnimationPlayer = res["player"]
	ap.play("cuts")
	ap.seek(2.0, true)
	ap.pause()
	await process_frame
	var n := 0
	for c in node.find_children("*", "MeshInstance3D", true, false):
		var m := c as MeshInstance3D
		if m.skin == null or not m.is_visible_in_tree():
			continue
		n += 1
		if n > 8:
			continue
		var sp := str(m.skeleton)
		var sk: Node = null
		if m.skeleton != NodePath():
			sk = m.get_node_or_null(m.skeleton)
		print("S mesh %-14s path=%s skelpath=%s resolves=%s parent=%s" % [str(m.name),
				str(node.get_path_to(m)), sp, str(sk != null), str(m.get_parent().name)])
	var leon := node.find_child("pl0000", true, false) as Node3D
	if leon == null:
		print("S no pl0000")
		quit(1)
		return
	var big: Skeleton3D = null
	for c in leon.find_children("*", "Skeleton3D", true, false):
		if (c as Skeleton3D).get_bone_count() > 100:
			big = c
	print("S big_skel=%s parent=%s" % [str(big.name), str(big.get_parent().name)])
	var g := big.get_bone_global_pose(40).origin
	print("S bone40_global=%s skel_global=%s" % [str(g), str(big.global_position)])
	var box := AABB()
	var first := true
	for c in leon.find_children("*", "MeshInstance3D", true, false):
		var m := c as MeshInstance3D
		if m.skin == null or not m.is_visible_in_tree():
			continue
		var b: AABB = m.get_aabb()
		var bb := AABB(m.global_transform * b.position, b.size)
		box = bb if first else box.merge(bb)
		first = false
	print("S visible_skin_box=%s .. %s" % [str(box.position), str(box.end)])
	quit(0)
