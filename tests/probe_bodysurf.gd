extends SceneTree
## Which texture each surface of the car body uses. The frame loses its mottling only when every
## 128x128 surface is flattened, so the grime sheet is shared by several parts; this maps surface
## to texture so the shared one can be named.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"


func _initialize() -> void:
	_go()


func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "sound": false})
	var rn: Node3D = ev["root"]
	world.add_child(rn)
	var body: MeshInstance3D = null
	for n in rn.find_children("*", "MeshInstance3D", true, false):
		if String(n.get_parent().name) == "obm1a00":
			body = n
	var mesh: Mesh = body.mesh
	var seen := {}
	for si in mesh.get_surface_count():
		var m: Material = mesh.surface_get_material(si)
		var dim := Vector2i.ZERO
		var sum := 0
		var alpha_min := 1.0
		if m is BaseMaterial3D:
			var t: Texture2D = (m as BaseMaterial3D).albedo_texture
			if t != null:
				dim = t.get_size()
				var img: Image = t.get_image()
				if img != null:
					var d: PackedByteArray = img.get_data()
					var n: int = mini(d.size(), 65536)
					for i in n:
						sum = (sum + d[i]) % 1000003
					if img.detect_alpha() != Image.ALPHA_NONE:
						alpha_min = 0.0
		var key := "%dx%d/%d" % [dim.x, dim.y, sum]
		var cnt: int = int(seen.get(key, 0)) + 1
		seen[key] = cnt
		print("B s%d %s hasa=%s" % [si, key, str(alpha_min < 0.5)])
	print("B distinct=%d" % seen.size())
	for k in seen:
		print("B group %s x%d" % [k, seen[k]])
	quit()
