class_name ProfilerInformationWindow
extends ScrollableDebuggerWindowBase
## 性能概况调试器窗口。


func on_draw_scrollable_window() -> void:
	draw.title("Memory")
	draw.begin_table()
	draw.draw_item("Static Memory", get_byte_length_string(int(OS.get_static_memory_usage())))
	draw.draw_item("Static Memory Peak", get_byte_length_string(int(OS.get_static_memory_peak_usage())))
	draw.draw_item("Video Memory", get_byte_length_string(int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))))
	draw.draw_item("Texture Memory", get_byte_length_string(int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))))
	draw.draw_item("Buffer Memory", get_byte_length_string(int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED))))
	draw.end_table()

	draw.space()
	draw.title("Objects")
	draw.begin_table()
	draw.draw_item("Object Count", "%.0f" % Performance.get_monitor(Performance.OBJECT_COUNT))
	draw.draw_item("Node Count", "%.0f" % Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	draw.draw_item("Orphan Node Count", "%.0f" % Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	draw.draw_item("Resource Count", "%.0f" % Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	draw.end_table()

	draw.space()
	draw.title("Game Framework")
	draw.begin_table()
	var event_component := GF.event()
	if event_component != null:
		draw.draw_item("Event Handler Count", str(event_component.event_handler_count))
		draw.draw_item("Event Pending Count", str(event_component.event_count))

	var object_pool_component := GF.object_pool()
	if object_pool_component != null:
		draw.draw_item("Object Pool Count", str(object_pool_component.count))

	draw.end_table()
