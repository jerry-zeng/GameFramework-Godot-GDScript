class_name SettingComponent
extends GameFrameworkComponent
## 游戏设置组件。

@export var setting_helper: Script = DefaultSettingHelper

var _setting_manager: SettingManager


var count: int:
	get:
		return _setting_manager.count


func on_init() -> void:
	super.on_init()
	_setting_manager = GameFrameworkEntry.get_module(SettingManager) as SettingManager
	if _setting_manager == null:
		GFLog.fatal("Setting manager is invalid.")
		return

	var helper := setting_helper.new() as SettingHelper
	if helper == null:
		GFLog.fatal("Setting helper is invalid.")
		return

	_setting_manager.set_setting_helper(helper)
	if not _setting_manager.load_settings():
		GFLog.warning("Load settings failure.")


func save_settings() -> void:
	_setting_manager.save_settings()


func get_all_setting_names() -> PackedStringArray:
	return _setting_manager.get_all_setting_names()


func has_setting(setting_name: String) -> bool:
	return _setting_manager.has_setting(setting_name)


func remove_setting(setting_name: String) -> bool:
	return _setting_manager.remove_setting(setting_name)


func remove_all_settings() -> void:
	_setting_manager.remove_all_settings()


func get_bool(setting_name: String, default_value: bool = false) -> bool:
	return _setting_manager.get_bool(setting_name, default_value)


func set_bool(setting_name: String, value: bool) -> void:
	_setting_manager.set_bool(setting_name, value)


func get_int(setting_name: String, default_value: int = 0) -> int:
	return _setting_manager.get_int(setting_name, default_value)


func set_int(setting_name: String, value: int) -> void:
	_setting_manager.set_int(setting_name, value)


func get_float(setting_name: String, default_value: float = 0.0) -> float:
	return _setting_manager.get_float(setting_name, default_value)


func set_float(setting_name: String, value: float) -> void:
	_setting_manager.set_float(setting_name, value)


func get_string(setting_name: String, default_value: String = "") -> String:
	return _setting_manager.get_string(setting_name, default_value)


func set_string(setting_name: String, value: String) -> void:
	_setting_manager.set_string(setting_name, value)


func get_object(setting_name: String, default_value: Variant = null) -> Variant:
	return _setting_manager.get_object(setting_name, default_value)


func set_object(setting_name: String, obj: Variant) -> void:
	_setting_manager.set_object(setting_name, obj)
