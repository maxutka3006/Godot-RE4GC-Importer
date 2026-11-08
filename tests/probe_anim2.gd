extends SceneTree
const P = preload("res://re4/RE4BinaryParser.gd")
const MB = preload("res://re4/MeshBuilder.gd")
const FM = preload("res://re4/FcvMotion.gd")
const RC = preload("res://re4/Re4Character.gd")

func _initialize() -> void:
	var c: Dictionary = P.open_container("res://../re4data/em/pl00.drs")
	var mesh: Dictionary = {}
	var fcv := PackedByteArray()
	for e in c["entries"]:
		var d: PackedByteArray = e["data"]
		if e["tag"] == "BIN" and mesh.is_empty():
			mesh = MB.parse(d)
		elif e["tag"] == "FCV" and fcv.is_empty():
			fcv = d
	var mo = FM.parse(fcv)
	if mo == null or not mo.ok or mo.is_camera or mo.n_frames < 5:
		for e in c["entries"]:
			if e["tag"] != "FCV":
				continue
			var m2 = FM.parse(e["data"])
			if m2 != null and m2.ok and not m2.is_camera and m2.n_frames >= 5:
				mo = m2
				break
	var ch: Dictionary = RC.build(mesh, mo, "probe", [])
	var pl: AnimationPlayer = ch["player"]
	print("anim_list=", pl.get_animation_list())
	for n in pl.get_animation_list():
		var an: Animation = pl.get_animation(n)
		var k0: int = 0 if an.get_track_count() == 0 else an.track_get_key_count(0)
		print("библиотека игрока ", n, ": треков ", an.get_track_count(), " ключей в 0-м ", k0, " length ", an.length)
	var lib: AnimationLibrary = pl.get_animation_library("re4")
	var an2: Animation = lib.get_animation("probe")
	print("сама библиотека: треков ", an2.get_track_count(), " ключей ", 0 if an2.get_track_count() == 0 else an2.track_get_key_count(0), " length ", an2.length)
	print("autoplay=", pl.autoplay, " current=", pl.current_animation)
	quit(0)
