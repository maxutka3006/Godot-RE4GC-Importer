extends SceneTree
## Materials of the car the cut-1 camera sits in: every surface of obm1a00 and its attach parts,
## with the transparency mode the importer gave it and the alpha range of its texture.

const EI = preload("res://re4/EvdImporter.gd")
const EVD := "/home/user/workspace/re4data/Evd/r120s00.evd"

var _cache := {}


func _initialize() -> void:
	_go()


func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


func _alpha_stats(tex: Texture2D) -> String:
	if tex == null:
		return "-"
	var key: int = tex.get_rid().get_id()
	if _cache.has(key):
		return String(_cache[key])
	var img: Image = tex.get_image()
	if img == null:
		return "noimg"
	var w: int = img.get_width()
	var h: int = img.get_height()
	var lo := 1.0
	var hi := 0.0
	var below := 0
	var n := 0
	for y in range(0, h, 4):
		for x in range(0, w, 4):
			var a: float = img.get_pixel(x, y).a
			lo = minf(lo, a)
			hi = maxf(hi, a)
			if a < 0.5:
				below += 1
			n += 1
	var s := "%dx%d a=%.2f..%.2f below50=%d%%" % [w, h, lo, hi, int(100.0 * float(below) / float(maxi(n, 1)))]
	_cache[key] = s
	return s


func _mode(bm: BaseMaterial3D) -> String:
	match bm.transparency:
		BaseMaterial3D.TRANSPARENCY_DISABLED:
			return "opaque"
		BaseMaterial3D.TRANSPARENCY_ALPHA:
			return "blend"
		BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			return "scissor"
		BaseMaterial3D.TRANSPARENCY_ALPHA_HASH:
			return "hash"
		BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS:
			return "depthpre"
	return "?"


func _go() -> void:
	var imp = EI.new()
	var ev: Dictionary = imp.build_event_scene(EVD, {"characters": true, "filters": false,
			"fade_in": false, "sound": false})
	print("G ok=", ev.get("ok", false))
	var rn: Node3D = ev["root"]
	root.add_child(rn)
	var meshes: Array = []
	_collect(rn, meshes)
	print("G meshes=", meshes.size())
	for mi in meshes:
		var p: String = String(mi.get_path())
		var aabb: AABB = mi.mesh.get_aabb() if mi.mesh != null else AABB()
		print("G node=%s size=(%.1f,%.1f,%.1f)" % [p, aabb.size.x, aabb.size.y, aabb.size.z])
		var mc: Mesh = mi.mesh
		for si in mc.get_surface_count():
			var m: Material = mi.get_surface_override_material(si)
			if m == null:
				m = mc.surface_get_material(si)
			if m == null:
				print("G   s%d material=null" % si)
				continue
			var bm := m as BaseMaterial3D
			if bm == null:
				print("G   s%d class=%s" % [si, m.get_class()])
				continue
			print("G   s%d %s alb=%s tex=%s" % [si, _mode(bm), str(bm.albedo_color), _alpha_stats(bm.albedo_texture)])
	quit()
