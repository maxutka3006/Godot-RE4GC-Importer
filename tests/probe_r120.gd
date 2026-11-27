extends SceneTree
## What r120.das carries, chunk by chunk, and how its SMD placement list is shaped:
## the room is one container, so the terrain question is which chunk holds the ground
## and how many records point at it.
const P = preload("res://re4/RE4BinaryParser.gd")

const PATH := "/home/user/workspace/re4data/St1/r120.das"

func _initialize() -> void:
	var d: Dictionary = P.open_container(PATH)
	print("C ok=%s kind=%s entries=%d" % [d.get("ok"), d.get("kind"), d.get("entries", []).size()])
	for it in d.get("entries", []):
		print("C  " + str(it.get("tag", "")) + " size=" + str(int(it.get("size", 0)))
				+ " at=" + str(int(it.get("off", 0))))
	quit()
