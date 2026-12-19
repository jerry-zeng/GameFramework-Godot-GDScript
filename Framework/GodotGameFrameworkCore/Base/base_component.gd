class_name BaseComponent
extends GameFrameworkComponent
## 基础组件。

@export_range(30, 120, 1) var frame_rate: int = 60:
	set(value):
		frame_rate = value
		Engine.max_fps = value

@export_range(0.0, 8.0, 1.0) var game_speed: float = 1.0:
	set(value):
		game_speed = maxf(value, 0.0)
		Engine.time_scale = game_speed

@export var editor_language: Language.Value = Language.Value.UNSPECIFIED

## 此模式下，框架会从 res://TheGame/ 目录下直接加载资源，而不是从 .pck 包中加载。仅在编辑器中有效。
@export var enable_editor_res_load: bool = false

var _shutdown := false
var _game_speed_before_pause := 1.0


var is_game_paused: bool:
	get:
		return game_speed <= 0.0


var is_normal_game_speed: bool:
	get:
		return game_speed == 1.0


func on_init() -> void:
	super.on_init()
	GFLog.set_helper(_default_log)
	GFLog.info("Godot Engine Version: %s" % Engine.get_version_info()["string"])
	Engine.max_fps = frame_rate
	Engine.time_scale = game_speed
	enable_editor_res_load = enable_editor_res_load and OS.has_feature("editor")


## 关闭必须发生在退树阶段：场景销毁时节点按深度优先删除，等到这里兄弟组件及其辅助器节点已被释放，
## 模块再回调辅助器会访问已释放对象。
func on_exit_tree() -> void:
	super.on_exit_tree()
	shutdown_framework()


func pause_game() -> void:
	if is_game_paused:
		return
	_game_speed_before_pause = game_speed
	game_speed = 0.0


func resume_game() -> void:
	if not is_game_paused:
		return
	game_speed = _game_speed_before_pause


func reset_normal_game_speed() -> void:
	if is_normal_game_speed:
		return
	game_speed = 1.0


## 关闭并清理核心框架中的所有模块。
func shutdown_framework() -> void:
	if _shutdown:
		return

	_shutdown = true
	GFLog.info("Shutdown Game Framework...")
	GameFrameworkEntry.shutdown()


static func _default_log(level: GFLog.Level, message: String) -> void:
	match level:
		GFLog.Level.DEBUG:
			print_rich("[color=white][DEBUG][/color]%s" % message)
		GFLog.Level.INFO:
			print_rich("[color=green][INFO][/color]%s" % message)
		GFLog.Level.WARNING:
			print_rich("[color=yellow][WARNING][/color] %s" % message)
			push_warning(message)
		GFLog.Level.ERROR:
			print_rich("[color=red][ERROR][/color] %s" % message)
			push_error(message)
		GFLog.Level.FATAL:
			print_rich("[color=red][FATAL][/color] %s" % message)
			push_error("[FATAL] %s" % message)
