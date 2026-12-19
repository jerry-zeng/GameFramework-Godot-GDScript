class_name GFLog
extends RefCounted
## 游戏框架日志。

enum Level {
	DEBUG,
	INFO,
	WARNING,
	ERROR,
	FATAL,
}

## 各等级是否输出。Release 构建可按需关闭，例如只保留 WARNING 及以上。
static var enabled_levels: int = 0b11111

static var _helper: Callable = Callable()


static func set_helper(helper: Callable) -> void:
	_helper = helper


static func get_helper() -> Callable:
	return _helper


static func debug(message: String) -> void:
	_write(Level.DEBUG, message)


static func info(message: String) -> void:
	_write(Level.INFO, message)


static func warning(message: String) -> void:
	_write(Level.WARNING, message)


static func error(message: String) -> void:
	_write(Level.ERROR, message)


static func fatal(message: String) -> void:
	_write(Level.FATAL, message)


static func _write(level: Level, message: String) -> void:
	if (enabled_levels & (1 << level)) == 0:
		return

	if _helper.is_valid():
		_helper.call(level, message)
	else:
		print(message)
