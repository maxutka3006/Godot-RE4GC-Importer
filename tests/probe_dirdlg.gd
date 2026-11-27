extends SceneTree
## Which signal a FileDialog sends when it is in folder mode and the OK button is pressed.
## The plugin connects only `file_selected`, and every folder entry of the menu does nothing —
## this tells for certain whether the engine emits `dir_selected` there instead.

func _initialize() -> void:
	var got: Array = []
	var d := FileDialog.new()
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.use_native_dialog = false
	d.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	d.current_dir = "/tmp"
	d.file_selected.connect(func(p: String) -> void: got.append("file_selected=" + p))
	d.dir_selected.connect(func(p: String) -> void: got.append("dir_selected=" + p))
	root.add_child(d)
	await process_frame
	await process_frame
	# the OK button of the dialog is wired to its own handler, so pressing it runs the same
	# path the user takes
	d.get_ok_button().emit_signal("pressed")
	await process_frame
	print("D mode=OPEN_DIR fired=%d %s" % [got.size(), str(got)])
	got.clear()
	d.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	await process_frame
	d.get_ok_button().emit_signal("pressed")
	await process_frame
	print("D mode=OPEN_FILE fired=%d %s" % [got.size(), str(got)])
	quit()
