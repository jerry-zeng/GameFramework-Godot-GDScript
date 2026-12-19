class_name PathInformationWindow
extends ScrollableDebuggerWindowBase
## 路径信息调试器窗口。


func on_draw_scrollable_window() -> void:
	draw.title("Path Information")
	draw.begin_table()
	draw.draw_item("User Data Dir (user://)", OS.get_user_data_dir())
	draw.draw_item("Resource Path (res://)", ProjectSettings.globalize_path("res://"))
	draw.draw_item("Executable Path", OS.get_executable_path())
	draw.draw_item("Cache Dir", OS.get_cache_dir())
	draw.draw_item("Config Dir", OS.get_config_dir())
	draw.draw_item("Data Dir", OS.get_data_dir())
	draw.draw_item("System Dir (Desktop)", OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP))
	draw.draw_item("System Dir (Documents)", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS))
	draw.draw_item("System Dir (Downloads)", OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS))
	draw.end_table()

	draw.space()
	draw.button("Open User Data Dir", func() -> void: OS.shell_open(OS.get_user_data_dir()))
	draw.new_line()
	draw.button("Open Resource Path", func() -> void: OS.shell_open(ProjectSettings.globalize_path("res://")))
