class_name DebuggerManager
extends GameFrameworkModule
## 调试器管理器。

var _debugger_window_root := DebuggerWindowGroup.new()
var _active_window := false


func _init() -> void:
	priority = -1


var active_window: bool:
	get:
		return _active_window
	set(value):
		_active_window = value


var debugger_window_root: DebuggerWindowGroup:
	get:
		return _debugger_window_root


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	if not _active_window:
		return

	_debugger_window_root.on_update(elapse_seconds, real_elapse_seconds)


func shutdown() -> void:
	_active_window = false
	_debugger_window_root.shutdown()


func register_debugger_window(path: String, debugger_window: DebuggerWindowBase, args: Array = []) -> void:
	if path.is_empty():
		GFLog.error("Path is invalid.")
		return

	if debugger_window == null:
		GFLog.error("Debugger window is invalid.")
		return

	_debugger_window_root.register_debugger_window(path, debugger_window)
	debugger_window.initialize(args)


func unregister_debugger_window(path: String) -> bool:
	return _debugger_window_root.unregister_debugger_window(path)


func get_debugger_window(path: String) -> DebuggerWindowBase:
	return _debugger_window_root.get_debugger_window(path)


func select_debugger_window(path: String) -> bool:
	return _debugger_window_root.select_debugger_window(path)
