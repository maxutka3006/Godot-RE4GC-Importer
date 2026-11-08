extends SceneTree
func _initialize() -> void:
	print("ps_method=", ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	print("ps_driver=", ProjectSettings.get_setting("rendering/rendering_device/driver"))
	print("cur_driver=", RenderingServer.get_current_rendering_driver_name())
	print("cur_method=", RenderingServer.get_current_rendering_method())
	print("adapter=", RenderingServer.get_video_adapter_name())
	print("vendor=", RenderingServer.get_video_adapter_vendor())
	quit()
