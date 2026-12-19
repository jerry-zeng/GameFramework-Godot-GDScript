class_name GraphicsInformationWindow
extends ScrollableDebuggerWindowBase
## 图形信息调试器窗口。


func on_draw_scrollable_window() -> void:
	var viewport := component.get_viewport()

	draw.title("Graphics Information")
	draw.begin_table()
	draw.draw_item("Rendering Method", RenderingServer.get_current_rendering_method())
	draw.draw_item("Rendering Driver", RenderingServer.get_current_rendering_driver_name())
	draw.draw_item("Adapter Name", RenderingServer.get_video_adapter_name())
	draw.draw_item("Adapter Vendor", RenderingServer.get_video_adapter_vendor())
	draw.draw_item("Adapter Type", str(RenderingServer.get_video_adapter_type()))
	draw.draw_item("Adapter API Version", RenderingServer.get_video_adapter_api_version())

	if viewport != null:
		draw.draw_item("MSAA 2D", str(viewport.msaa_2d))
		draw.draw_item("MSAA 3D", str(viewport.msaa_3d))
		draw.draw_item("Screen Space AA", str(viewport.screen_space_aa))
		draw.draw_item("TAA", str(viewport.use_taa))
		draw.draw_item("Scaling 3D Mode", str(viewport.scaling_3d_mode))
		draw.draw_item("Scaling 3D Scale", "%.2f" % viewport.scaling_3d_scale)

	draw.draw_item("Objects In Frame", "%.0f" % Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	draw.draw_item("Primitives In Frame", "%.0f" % Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	draw.draw_item("Draw Calls In Frame", "%.0f" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	draw.draw_item("Video Memory", get_byte_length_string(int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))))
	draw.draw_item("Texture Memory", get_byte_length_string(int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))))
	draw.draw_item("Buffer Memory", get_byte_length_string(int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED))))
	draw.end_table()
