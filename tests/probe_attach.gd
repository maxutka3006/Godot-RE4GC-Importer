extends SceneTree
## What hangs on Leon: each attached bin with its bounding box relative to his root, so a stray
## spike in the render can be named instead of guessed.
const EI = preload("res://re4/EvdImporter.gd")


func _box(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var b: AABB = m.get_aabb()
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out


func _initialize() -> void:
	var r: Dictionary = EI.new().build_event_scene("res://../re4data/Evd/r100s03.evd", {"characters": true})
	var root: Node3D = r["root"]
	var ch: Node3D = root.get_node_or_null("Characters")
	for c in ch.get_children():
		var n := c as Node3D
		var b := _box(n)
		var sk: Node = n.get_node_or_null("Skeleton3D")
		var nb: int = (sk as Skeleton3D).get_bone_count() if sk is Skeleton3D else 0
		print("%-10s bones=%-3d aabb pos=(%.2f,%.2f,%.2f) size=(%.2f,%.2f,%.2f)" % [n.name, nb,
				b.position.x, b.position.y, b.position.z, b.size.x, b.size.y, b.size.z])
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var bb: AABB = m.get_aabb()
			print("   %-14s pos=(%.2f,%.2f,%.2f) size=(%.2f,%.2f,%.2f) surf=%d" % [m.name,
					bb.position.x, bb.position.y, bb.position.z, bb.size.x, bb.size.y, bb.size.z,
					m.mesh.get_surface_count() if m.mesh != null else -1])
	quit(0)
