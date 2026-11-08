extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")
const T = preload("res://re4/TplTexture.gd")


func md5(d: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(d)
	return ctx.finish().hex_encode()


func _initialize() -> void:
	var c: Dictionary = P.open_container(ProjectSettings.globalize_path("res://../re4data/em/pl00.drs"))
	for e in c.entries:
		if e.tag != "TPL" or not (int(e.index) in [3, 11]):
			continue
		print("=== entry ", e.index, " size ", e.size)
		var pr: Dictionary = T.parse(e.data)
		if not pr.ok:
			print("  parse error: ", pr.error)
			continue
		for tex in pr.textures:
			var img: Image = T.to_image(tex)
			var d := img.get_data()
			print("  tex %d %s %dx%d data %d md5 %s" % [tex.index, tex.fmt_name, tex.width, tex.height,
					tex.data.size(), md5(d).substr(0, 12)])
			print("     first pixels: ", d.slice(0, 16))
	quit(0)
