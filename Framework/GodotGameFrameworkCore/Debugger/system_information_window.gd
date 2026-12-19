class_name SystemInformationWindow
extends ScrollableDebuggerWindowBase
## 系统信息调试器窗口。


func on_draw_scrollable_window() -> void:
	draw.title("System Information")
	draw.begin_table()
	draw.draw_item("Operating System", "%s %s" % [OS.get_name(), OS.get_version()])
	draw.draw_item("Distribution", OS.get_distribution_name())
	draw.draw_item("Model Name", OS.get_model_name())
	draw.draw_item("Processor", OS.get_processor_name())
	draw.draw_item("Processor Count", str(OS.get_processor_count()))

	var memory_info: Dictionary = OS.get_memory_info()
	if memory_info.has("physical"):
		draw.draw_item("Physical Memory", get_byte_length_string(int(memory_info["physical"])))

	if memory_info.has("free"):
		draw.draw_item("Free Memory", get_byte_length_string(int(memory_info["free"])))

	if memory_info.has("available"):
		draw.draw_item("Available Memory", get_byte_length_string(int(memory_info["available"])))

	draw.draw_item("Static Memory", get_byte_length_string(int(OS.get_static_memory_usage())))
	draw.draw_item("Static Memory Peak", get_byte_length_string(int(OS.get_static_memory_peak_usage())))
	draw.draw_item("Locale", OS.get_locale())
	draw.draw_item("Locale Language", OS.get_locale_language())
	draw.draw_item("Unique ID", OS.get_unique_id())
	draw.draw_item("Process ID", str(OS.get_process_id()))
	draw.draw_item("Sandboxed", str(OS.is_sandboxed()))
	draw.draw_item("Low Processor Usage Mode", str(OS.low_processor_usage_mode))
	draw.end_table()
