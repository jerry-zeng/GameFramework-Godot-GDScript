class_name TimeInformationWindow
extends ScrollableDebuggerWindowBase
## 时间信息调试器窗口。


func on_draw_scrollable_window() -> void:
	draw.title("Time Information")
	draw.begin_table()
	draw.draw_item("Time Scale", "%.2f" % Engine.time_scale)
	draw.draw_item("Process Frames", str(Engine.get_process_frames()))
	draw.draw_item("Physics Frames", str(Engine.get_physics_frames()))
	draw.draw_item("Max FPS", "Unlimited" if Engine.max_fps == 0 else str(Engine.max_fps))
	draw.draw_item("Physics Ticks Per Second", str(Engine.physics_ticks_per_second))
	draw.draw_item("Ticks", "%d ms / %d us" % [Time.get_ticks_msec(), Time.get_ticks_usec()])
	draw.draw_item("Date Time (Local)", Time.get_datetime_string_from_system(false, true))
	draw.draw_item("Date Time (UTC)", Time.get_datetime_string_from_system(true, true))

	var time_zone: Dictionary = Time.get_time_zone_from_system()
	if time_zone.has("name") and time_zone.has("bias"):
		var zone_name: String = time_zone["name"]
		var zone_bias: int = time_zone["bias"]
		draw.draw_item("Time Zone", "%s (bias %d min)" % [zone_name, zone_bias])

	draw.draw_item("Unix Time", "%.0f" % Time.get_unix_time_from_system())
	draw.end_table()
