class_name DebuggerWindowGroup
extends DebuggerWindowBase
## 调试器窗口组，按 '/' 分级的路径注册调试器窗口。

var _names := PackedStringArray()
var _windows: Array[DebuggerWindowBase] = []
var _selected_index := 0


var debugger_window_count: int:
	get:
		return _windows.size()


var selected_index: int:
	get:
		return _selected_index
	set(value):
		_selected_index = value


var selected_window: DebuggerWindowBase:
	get:
		if _selected_index < 0 or _selected_index >= _windows.size():
			return null
		return _windows[_selected_index]


func shutdown() -> void:
	for debugger_window in _windows:
		debugger_window.shutdown()

	_names.clear()
	_windows.clear()


func on_enter() -> void:
	var debugger_window := selected_window
	if debugger_window != null:
		debugger_window.on_enter()


func on_leave() -> void:
	var debugger_window := selected_window
	if debugger_window != null:
		debugger_window.on_leave()


func on_update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	var debugger_window := selected_window
	if debugger_window != null:
		debugger_window.on_update(elapse_seconds, real_elapse_seconds)


func get_debugger_window_names() -> PackedStringArray:
	return _names


func get_debugger_window(path: String) -> DebuggerWindowBase:
	if path.is_empty():
		return null

	var pos := path.find("/")
	if pos < 0 or pos >= path.length() - 1:
		return _internal_get_debugger_window(path)

	var group_name := path.substr(0, pos)
	var left_path := path.substr(pos + 1)
	var debugger_window_group := _internal_get_debugger_window(group_name) as DebuggerWindowGroup
	if debugger_window_group == null:
		return null

	return debugger_window_group.get_debugger_window(left_path)


func select_debugger_window(path: String) -> bool:
	if path.is_empty():
		return false

	var pos := path.find("/")
	if pos < 0 or pos >= path.length() - 1:
		return _internal_select_debugger_window(path)

	var group_name := path.substr(0, pos)
	var left_path := path.substr(pos + 1)
	var debugger_window_group := _internal_get_debugger_window(group_name) as DebuggerWindowGroup
	if debugger_window_group == null or not _internal_select_debugger_window(group_name):
		return false

	return debugger_window_group.select_debugger_window(left_path)


func register_debugger_window(path: String, debugger_window: DebuggerWindowBase) -> void:
	if path.is_empty():
		GFLog.error("Path is invalid.")
		return

	var pos := path.find("/")
	if pos < 0 or pos >= path.length() - 1:
		if _internal_get_debugger_window(path) != null:
			GFLog.error("Debugger window has been registered.")
			return

		_names.append(path)
		_windows.append(debugger_window)
		return

	var group_name := path.substr(0, pos)
	var left_path := path.substr(pos + 1)
	var debugger_window_group := _internal_get_debugger_window(group_name) as DebuggerWindowGroup
	if debugger_window_group == null:
		if _internal_get_debugger_window(group_name) != null:
			GFLog.error("Debugger window has been registered, can not create debugger window group.")
			return

		debugger_window_group = DebuggerWindowGroup.new()
		_names.append(group_name)
		_windows.append(debugger_window_group)

	debugger_window_group.register_debugger_window(left_path, debugger_window)


func unregister_debugger_window(path: String) -> bool:
	if path.is_empty():
		return false

	var pos := path.find("/")
	if pos < 0 or pos >= path.length() - 1:
		var debugger_window := _internal_get_debugger_window(path)
		if debugger_window == null:
			return false

		var index := _windows.find(debugger_window)
		debugger_window.shutdown()
		_names.remove_at(index)
		_windows.remove_at(index)
		return true

	var group_name := path.substr(0, pos)
	var left_path := path.substr(pos + 1)
	var debugger_window_group := _internal_get_debugger_window(group_name) as DebuggerWindowGroup
	if debugger_window_group == null:
		return false

	return debugger_window_group.unregister_debugger_window(left_path)


func _internal_get_debugger_window(window_name: String) -> DebuggerWindowBase:
	var index := _names.find(window_name)
	if index < 0:
		return null
	return _windows[index]


func _internal_select_debugger_window(window_name: String) -> bool:
	var index := _names.find(window_name)
	if index < 0:
		return false

	_selected_index = index
	return true
