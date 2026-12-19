class_name SettingManager
extends GameFrameworkModule
## 游戏配置管理器。

var _setting_helper: SettingHelper


var count: int:
	get:
		return _setting_helper.get_all_setting_names().size()


func set_setting_helper(setting_helper: SettingHelper) -> void:
	if setting_helper == null:
		push_error("Setting helper is invalid.")
		return
	_setting_helper = setting_helper


func load_settings() -> bool:
	if _setting_helper == null:
		push_error("You must set setting helper first.")
		return false
	return _setting_helper.load_settings()


func save_settings() -> bool:
	if _setting_helper == null:
		push_error("You must set setting helper first.")
		return false
	return _setting_helper.save_settings()


func get_all_setting_names() -> PackedStringArray:
	return _setting_helper.get_all_setting_names()


func has_setting(setting_name: String) -> bool:
	return _setting_helper.has_setting(setting_name)


func remove_setting(setting_name: String) -> bool:
	return _setting_helper.remove_setting(setting_name)


func remove_all_settings() -> void:
	_setting_helper.remove_all_settings()


func get_bool(setting_name: String, default_value: bool = false) -> bool:
	return _setting_helper.get_bool(setting_name, default_value)


func set_bool(setting_name: String, value: bool) -> void:
	_setting_helper.set_bool(setting_name, value)


func get_int(setting_name: String, default_value: int = 0) -> int:
	return _setting_helper.get_int(setting_name, default_value)


func set_int(setting_name: String, value: int) -> void:
	_setting_helper.set_int(setting_name, value)


func get_float(setting_name: String, default_value: float = 0.0) -> float:
	return _setting_helper.get_float(setting_name, default_value)


func set_float(setting_name: String, value: float) -> void:
	_setting_helper.set_float(setting_name, value)


func get_string(setting_name: String, default_value: String = "") -> String:
	return _setting_helper.get_string(setting_name, default_value)


func set_string(setting_name: String, value: String) -> void:
	_setting_helper.set_string(setting_name, value)


func get_object(setting_name: String, default_value: Variant = null) -> Variant:
	return _setting_helper.get_object(setting_name, default_value)


func set_object(setting_name: String, obj: Variant) -> void:
	_setting_helper.set_object(setting_name, obj)


func shutdown() -> void:
	_setting_helper = null
