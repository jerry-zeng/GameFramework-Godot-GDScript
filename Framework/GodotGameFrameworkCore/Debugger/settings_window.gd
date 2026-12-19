class_name SettingsWindow
extends ScrollableDebuggerWindowBase
## 调试器设置窗口。


func on_draw_scrollable_window() -> void:
	draw.title("Window Settings")
	draw.begin_table()
	draw.draw_item("Icon Position", str(component.icon_position))
	draw.draw_item("Window Position", str(component.window_position))
	draw.draw_item("Window Scale", "%.2f" % component.window_scale)
	draw.end_table()
	draw.space()

	draw.label("Window Scale:")
	draw.button("-0.25", func() -> void: _set_scale(component.window_scale - 0.25))
	draw.button("+0.25", func() -> void: _set_scale(component.window_scale + 0.25))
	draw.button("0.5x", func() -> void: _set_scale(0.5))
	draw.button("1.0x", func() -> void: _set_scale(1.0))
	draw.button("1.5x", func() -> void: _set_scale(1.5))
	draw.button("2.0x", func() -> void: _set_scale(2.0))
	draw.new_line()
	draw.space()

	draw.button("Reset Layout", component.reset_layout)
	draw.new_line()
	draw.space()

	draw.title("Console Settings")
	draw.label("Max Line: %d" % _get_console_max_line())
	draw.button("-50", func() -> void: _add_console_max_line(-50))
	draw.button("+50", func() -> void: _add_console_max_line(50))
	draw.new_line()


func _set_scale(scale: float) -> void:
	component.window_scale = scale
	component.save_layout_settings()


func _get_console_max_line() -> int:
	var console_window := component.console_window
	return console_window.max_line if console_window != null else 0


func _add_console_max_line(delta: int) -> void:
	var console_window := component.console_window
	if console_window != null:
		console_window.max_line = clampi(console_window.max_line + delta, 50, 1000)
