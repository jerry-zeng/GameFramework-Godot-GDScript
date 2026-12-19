class_name InputInformationWindow
extends ScrollableDebuggerWindowBase
## 输入信息调试器窗口。


func on_draw_scrollable_window() -> void:
	draw.title("Input Information")
	draw.begin_table()
	draw.draw_item("Mouse Position (Viewport)", str(component.get_viewport().get_mouse_position()))
	draw.draw_item("Mouse Position (Screen)", str(DisplayServer.mouse_get_position()))
	draw.draw_item("Mouse Mode", str(Input.mouse_mode))
	draw.draw_item("Mouse Button Mask", str(Input.get_mouse_button_mask()))
	draw.draw_item("Use Accumulated Input", str(Input.use_accumulated_input))
	draw.draw_item("Accelerometer", str(Input.get_accelerometer()))
	draw.draw_item("Gravity", str(Input.get_gravity()))
	draw.draw_item("Gyroscope", str(Input.get_gyroscope()))
	draw.draw_item("Magnetometer", str(Input.get_magnetometer()))
	draw.end_table()

	draw.space()
	draw.title("Connected Joypads")
	var joypads := Input.get_connected_joypads()
	if joypads.is_empty():
		draw.label("<None>")
	else:
		draw.begin_table()
		for device in joypads:
			draw.draw_item("Joypad %d" % device, "%s (%s)" % [Input.get_joy_name(device), Input.get_joy_guid(device)])

		draw.end_table()
