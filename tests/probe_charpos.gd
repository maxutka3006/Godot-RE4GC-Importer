extends SceneTree
## Where does the character's geometry actually land? Node, skeleton, bones, mesh AABBs.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r100s03.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var imp = EI.new()
	var anchors := {
		"pl0000": {"pos": Vector3(-82900, 860, -33660), "rot": Vector3(0, 0.0, 0)},
		"em1000": {"pos": Vector3(-79116, 860, -38890), "rot": Vector3(0, -79.64, 0)}}
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "anchors": anchors})
	var rn: Node3D = ev["root"]
	get_root().add_child(rn)
	var pl: AnimationPlayer = ev["player"]
	pl.play("cuts")
	pl.seek(0.0, true)
	for i in 4:
		await process_frame

	for nm in ["pl0000", "em1000"]:
		var ch: Node3D = rn.get_node_or_null("Characters/" + nm)
		if ch == null:
			print("P %s missing" % nm)
			continue
		var g := ch.global_position
		print("P %s node=(%.2f, %.2f, %.2f) scale=(%.3f, %.3f, %.3f)" % [
				nm, g.x, g.y, g.z, ch.scale.x, ch.scale.y, ch.scale.z])
		for s in ch.find_children("*", "Skeleton3D", true, false):
			print("P   skel %s global=(%.2f, %.2f, %.2f) bones=%d" % [
					s.name, s.global_position.x, s.global_position.y, s.global_position.z,
					s.get_bone_count()])
			if s.get_bone_count() > 0:
				print("P    bone0 rest=%s pose=%s" % [
						str(s.get_bone_rest(0).origin), str(s.get_bone_pose_position(0))])
		var meshes: Array = ch.find_children("*", "MeshInstance3D", true, false)
		print("P   meshes=%d" % meshes.size())
		var i := 0
		for m in meshes:
			var gt: Transform3D = m.global_transform
			var ab: AABB = m.get_aabb()
			var c: Vector3 = gt * ab.get_center()
			print("M %d/%d %s origin=(%.2f, %.2f, %.2f) c=(%.2f, %.2f, %.2f) size=(%.2f, %.2f, %.2f) skel=%s" % [
					i, meshes.size(), m.name,
					gt.origin.x, gt.origin.y, gt.origin.z,
					c.x, c.y, c.z, ab.size.x, ab.size.y, ab.size.z, str(m.skeleton)])
			i += 1
			if i >= 8:
				print("M   ... %d more" % (meshes.size() - 8))
				break
	quit()
