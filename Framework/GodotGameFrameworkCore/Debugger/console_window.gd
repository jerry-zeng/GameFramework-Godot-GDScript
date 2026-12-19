class_name ConsoleWindow
extends DebuggerWindowBase
## 控制台调试器窗口。捕获框架日志与引擎原生日志，支持级别过滤、锁定滚动、行选中查看堆栈与复制。

const SETTING_LOCK_SCROLL := "Debugger.Console.LockScroll"
const SETTING_DEBUG_FILTER := "Debugger.Console.DebugFilter"
const SETTING_INFO_FILTER := "Debugger.Console.InfoFilter"
const SETTING_WARNING_FILTER := "Debugger.Console.WarningFilter"
const SETTING_ERROR_FILTER := "Debugger.Console.ErrorFilter"
const SETTING_FATAL_FILTER := "Debugger.Console.FatalFilter"
const GODOT_LOG_FILE := "user://logs/godot.log"

var _component: DebuggerComponent
var _log_nodes: Array[LogNode] = []
var _pending_log_nodes: Array[LogNode] = []
var _selected_node: LogNode
var _max_line := 100
var _lock_scroll := true
var _debug_filter := true
var _info_filter := true
var _warning_filter := true
var _error_filter := true
var _fatal_filter := true
var _godot_log_pos := 0
var _previous_log_helper := Callable()
var _log_hooked := false


## 最大日志行数。
var max_line: int:
	get:
		return _max_line
	set(value):
		_max_line = maxi(1, value)


## 是否锁定滚动（自动滚动到最新日志）。
var lock_scroll: bool:
	get:
		return _lock_scroll
	set(value):
		_lock_scroll = value
		_save_bool_setting(SETTING_LOCK_SCROLL, value)


var debug_filter: bool:
	get:
		return _debug_filter
	set(value):
		_debug_filter = value
		_save_bool_setting(SETTING_DEBUG_FILTER, value)


var info_filter: bool:
	get:
		return _info_filter
	set(value):
		_info_filter = value
		_save_bool_setting(SETTING_INFO_FILTER, value)


var warning_filter: bool:
	get:
		return _warning_filter
	set(value):
		_warning_filter = value
		_save_bool_setting(SETTING_WARNING_FILTER, value)


var error_filter: bool:
	get:
		return _error_filter
	set(value):
		_error_filter = value
		_save_bool_setting(SETTING_ERROR_FILTER, value)


var fatal_filter: bool:
	get:
		return _fatal_filter
	set(value):
		_fatal_filter = value
		_save_bool_setting(SETTING_FATAL_FILTER, value)


func initialize(args: Array = []) -> void:
	if not args.is_empty():
		_component = args[0] as DebuggerComponent

	if _component == null:
		_component = GameEntry.get_component(DebuggerComponent) as DebuggerComponent

	_load_settings()
	_hook_framework_log()
	_init_godot_log_capture()


func shutdown() -> void:
	_unhook_framework_log()
	clear()


func on_update(_elapse_seconds: float, _real_elapse_seconds: float) -> void:
	_pump()
	_poll_godot_log()


func on_draw() -> void:
	_pump()
	if _component == null:
		return

	var counts := _refresh_counts()
	var draw := _component.draw
	draw.scroll_following = _lock_scroll and _selected_node == null

	# ---- 工具条 ----
	draw.button("Clear All", clear)
	draw.toggle(_lock_scroll, "Lock Scroll", func(value: bool) -> void: lock_scroll = value)
	draw.toggle(_debug_filter, "Debug (%d)" % counts["debug"], func(value: bool) -> void: debug_filter = value)
	draw.toggle(_info_filter, "Info (%d)" % counts["info"], func(value: bool) -> void: info_filter = value)
	draw.toggle(_warning_filter, "Warning (%d)" % counts["warning"], func(value: bool) -> void: warning_filter = value)
	draw.toggle(_error_filter, "Error (%d)" % counts["error"], func(value: bool) -> void: error_filter = value)
	draw.toggle(_fatal_filter, "Fatal (%d)" % counts["fatal"], func(value: bool) -> void: fatal_filter = value)
	draw.new_line()
	draw.separator()

	# ---- 日志行 ----
	for log_node in _log_nodes:
		if not _is_passed_filter(log_node.log_level):
			continue

		var selected := log_node == _selected_node
		var line := "[%s][%d] %s" % [log_node.log_time, log_node.log_frame_count, log_node.log_message]
		var inner := "%s[color=%s]%s[/color]%s" % [
			"[bgcolor=#2A3A50]" if selected else "",
			_get_log_level_color(log_node.log_level),
			DebuggerDraw.esc(line),
			"[/bgcolor]" if selected else ""
		]

		var captured_node := log_node
		draw.link(inner, func() -> void:
			_selected_node = null if _selected_node == captured_node else captured_node
		)
		draw.new_line()

	# ---- 选中详情 ----
	if _selected_node != null:
		draw.separator()
		draw.button("Copy", func() -> void:
			var stack := "" if _selected_node.stack_track.is_empty() else "\n" + _selected_node.stack_track
			DisplayServer.clipboard_set(_selected_node.log_message + stack)
		)
		draw.button("Deselect", func() -> void: _selected_node = null)
		draw.new_line()
		draw.append_raw("[color=%s]%s[/color]\n" % [
			_get_log_level_color(_selected_node.log_level),
			DebuggerDraw.esc(_selected_node.log_message)
		])
		if not _selected_node.stack_track.is_empty():
			draw.append_raw("[color=#8899AA]%s[/color]\n" % DebuggerDraw.esc(_selected_node.stack_track))


## 获取各级别日志数量（供 FPS 图标变色等使用）。
func get_log_counts() -> Dictionary:
	_pump()
	return _refresh_counts()


## 清空全部日志。
func clear() -> void:
	_selected_node = null
	_pending_log_nodes.clear()
	_log_nodes.clear()


func _pump() -> void:
	while not _pending_log_nodes.is_empty():
		_log_nodes.append(_pending_log_nodes.pop_front())

	while _log_nodes.size() > _max_line:
		var dropped: LogNode = _log_nodes.pop_front()
		if dropped == _selected_node:
			_selected_node = null


func _refresh_counts() -> Dictionary:
	var counts := {"debug": 0, "info": 0, "warning": 0, "error": 0, "fatal": 0}
	for log_node in _log_nodes:
		match log_node.log_level:
			GFLog.Level.DEBUG:
				counts["debug"] += 1
			GFLog.Level.INFO:
				counts["info"] += 1
			GFLog.Level.WARNING:
				counts["warning"] += 1
			GFLog.Level.ERROR:
				counts["error"] += 1
			GFLog.Level.FATAL:
				counts["fatal"] += 1

	return counts


func _is_passed_filter(level: GFLog.Level) -> bool:
	match level:
		GFLog.Level.DEBUG:
			return _debug_filter
		GFLog.Level.INFO:
			return _info_filter
		GFLog.Level.WARNING:
			return _warning_filter
		GFLog.Level.ERROR:
			return _error_filter
		GFLog.Level.FATAL:
			return _fatal_filter

	return true


static func _get_log_level_color(level: GFLog.Level) -> String:
	match level:
		GFLog.Level.DEBUG:
			return "#888888"
		GFLog.Level.INFO:
			return "#FFFFFF"
		GFLog.Level.WARNING:
			return "#FFFF00"
		GFLog.Level.ERROR:
			return "#FF5050"
		GFLog.Level.FATAL:
			return "#FF00FF"

	return "#FFFFFF"


func _load_settings() -> void:
	var setting := GF.setting()
	if setting == null:
		return

	_lock_scroll = setting.get_bool(SETTING_LOCK_SCROLL, true)
	_debug_filter = setting.get_bool(SETTING_DEBUG_FILTER, true)
	_info_filter = setting.get_bool(SETTING_INFO_FILTER, true)
	_warning_filter = setting.get_bool(SETTING_WARNING_FILTER, true)
	_error_filter = setting.get_bool(SETTING_ERROR_FILTER, true)
	_fatal_filter = setting.get_bool(SETTING_FATAL_FILTER, true)


static func _save_bool_setting(setting_name: String, value: bool) -> void:
	var setting := GF.setting()
	if setting == null:
		return

	setting.set_bool(setting_name, value)
	setting.save_settings()


# ── 框架日志捕获 ──

## 串联框架日志辅助器，把框架日志同时写入控制台。
func _hook_framework_log() -> void:
	if _log_hooked:
		return

	_previous_log_helper = GFLog.get_helper()
	var previous := _previous_log_helper
	GFLog.set_helper(func(level: GFLog.Level, message: String) -> void:
		if previous.is_valid():
			previous.call(level, message)
		_enqueue(level, message, "")
	)
	_log_hooked = true


func _unhook_framework_log() -> void:
	if not _log_hooked:
		return

	_log_hooked = false
	GFLog.set_helper(_previous_log_helper)
	_previous_log_helper = Callable()


func _enqueue(level: GFLog.Level, message: String, stack_track: String) -> void:
	_pending_log_nodes.append(LogNode.create(level, message, stack_track))


# ── Godot 原生日志捕获 ──

## 记录引擎日志文件当前位置，跳过已有历史日志。
func _init_godot_log_capture() -> void:
	if not FileAccess.file_exists(GODOT_LOG_FILE):
		return

	var file := FileAccess.open(GODOT_LOG_FILE, FileAccess.READ)
	if file == null:
		return

	_godot_log_pos = file.get_length()
	file.close()


## 轮询 Godot 日志文件，把新增的完整行作为控制台日志入队。
func _poll_godot_log() -> void:
	if not FileAccess.file_exists(GODOT_LOG_FILE):
		return

	var file := FileAccess.open(GODOT_LOG_FILE, FileAccess.READ)
	if file == null:
		return

	var length := file.get_length()
	if length < _godot_log_pos:
		_godot_log_pos = 0

	if length <= _godot_log_pos:
		return

	file.seek(_godot_log_pos)
	var chunk := file.get_buffer(length - _godot_log_pos)
	file.close()

	# 只消费到最后一个换行符，末尾不完整的行留到下次轮询。
	var last_newline := chunk.rfind(0x0A)
	if last_newline < 0:
		return

	_godot_log_pos += last_newline + 1
	var text := chunk.slice(0, last_newline + 1).get_string_from_utf8()
	for line in text.split("\n", false):
		var trimmed := line.strip_edges()
		if trimmed.is_empty():
			continue

		var parsed: Dictionary = _parse_godot_log_line(trimmed)
		if not parsed.has("message"):
			continue

		var level: GFLog.Level = parsed["level"]
		var message: String = parsed["message"]
		_enqueue(level, message, "")


## 解析 Godot 日志行，返回包含 level 与 message 的字典，缺少 message 表示该行应跳过（引擎引导噪声）。
func _parse_godot_log_line(line: String) -> Dictionary:
	if line.contains("ERROR:"):
		return {"level": GFLog.Level.ERROR, "message": _extract_meaningful_message(line, "ERROR:")}

	if line.contains("WARNING:"):
		return {"level": GFLog.Level.WARNING, "message": _extract_meaningful_message(line, "WARNING:")}

	if line.contains("INFO:"):
		return {"level": GFLog.Level.INFO, "message": _extract_meaningful_message(line, "INFO:")}

	if line.contains("DEBUG:"):
		return {"level": GFLog.Level.DEBUG, "message": _extract_meaningful_message(line, "DEBUG:")}

	# Godot 脚本错误: "E 0:00:01.234   ..."
	if line.begins_with("E ") or line.begins_with("E\t"):
		return {"level": GFLog.Level.ERROR, "message": line}

	# 堆栈 / 源码引用行：缩进的错误详情
	if (line.begins_with("<C++") or line.begins_with("<C#")) \
			and (line.contains("错误") or line.contains("Error") or line.contains("error")):
		return {"level": GFLog.Level.ERROR, "message": line}

	# Godot 调试输出，跳过引擎启动横幅 / 模块加载等纯信息行
	if line.length() > 2 and not line.begins_with("//"):
		if line.begins_with("Godot Engine") \
				or line.begins_with("Module ") \
				or line.begins_with("OpenGL") \
				or line.begins_with("Vulkan") \
				or line.begins_with("D3D12"):
			return {"level": GFLog.Level.INFO}

		return {"level": GFLog.Level.INFO, "message": line}

	return {"level": GFLog.Level.INFO}


## 从 Godot 错误 / 警告行中提取有意义的消息，截取 "   at:" 之前的部分作为摘要。
static func _extract_meaningful_message(line: String, prefix: String) -> String:
	var index := line.find(prefix)
	if index < 0:
		return line

	var after := line.substr(index + prefix.length()).strip_edges()
	var at_index := after.find("   at:")
	if at_index > 0:
		after = after.substr(0, at_index).strip_edges()

	return "[Godot] %s" % after
