class_name ScreenInformationWindow
extends ScrollableDebuggerWindowBase
## 屏幕信息调试器窗口。


func on_draw_scrollable_window() -> void:
	var window := component.get_window()

	draw.title("Screen Information")
	draw.begin_table()
	draw.draw_item("Screen Count", str(DisplayServer.get_screen_count()))
	draw.draw_item("Current Screen", str(DisplayServer.window_get_current_screen()))
	draw.draw_item("Screen Size", str(DisplayServer.screen_get_size()))
	draw.draw_item("Screen DPI", str(DisplayServer.screen_get_dpi()))
	draw.draw_item("Screen Refresh Rate", "%.2f Hz" % DisplayServer.screen_get_refresh_rate())
	draw.draw_item("Screen Scale", "%.2f" % DisplayServer.screen_get_scale())
	draw.draw_item("Screen Orientation", str(DisplayServer.screen_get_orientation()))
	draw.draw_item("Window Size", str(DisplayServer.window_get_size()))
	draw.draw_item("Window Position", str(DisplayServer.window_get_position()))
	draw.draw_item("Window Mode", str(DisplayServer.window_get_mode()))
	draw.draw_item("VSync Mode", str(DisplayServer.window_get_vsync_mode()))
	draw.draw_item("Touchscreen Available", str(DisplayServer.is_touchscreen_available()))

	if window != null:
		draw.draw_item("Viewport Size", str(window.get_visible_rect().size))
		draw.draw_item("Content Scale Mode", str(window.content_scale_mode))
		draw.draw_item("Content Scale Aspect", str(window.content_scale_aspect))
		draw.draw_item("Content Scale Size", str(window.content_scale_size))
		draw.draw_item("Content Scale Factor", "%.2f" % window.content_scale_factor)

	draw.end_table()
