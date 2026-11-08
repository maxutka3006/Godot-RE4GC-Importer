extends SceneTree


func _initialize() -> void:
	print("R method=%s" % RenderingServer.get_current_rendering_method())
	print("R setting=%s" % str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "?")))
	print("R driver=%s" % str(ProjectSettings.get_setting("rendering/rendering_device/driver", "?")))
	print("R adapter=%s" % RenderingServer.get_video_adapter_name())
	quit()
