class_name DefaultSettingHelper
extends SettingHelper
## 默认游戏设置辅助器，将数据以键值对方式存储在 user://Settings.cfg。

const SECTION_NAME := "Settings"

var _file_path := "user://Settings.cfg"
var _config_file := ConfigFile.new()


func load_settings() -> bool:
	var err := _config_file.load(_file_path)
	if err == OK or err == ERR_FILE_NOT_FOUND:
		return true

	GFLog.warning("Load settings failure with error '%s'." % error_string(err))
	return false


func save_settings() -> bool:
	var err := _config_file.save(_file_path)
	if err == OK:
		return true

	GFLog.warning("Save settings failure with error '%s'." % error_string(err))
	return false


func get_all_setting_names() -> PackedStringArray:
	if not _config_file.has_section(SECTION_NAME):
		return PackedStringArray()
	return _config_file.get_section_keys(SECTION_NAME)


func has_setting(setting_name: String) -> bool:
	return _config_file.has_section_key(SECTION_NAME, setting_name)


func remove_setting(setting_name: String) -> bool:
	if not has_setting(setting_name):
		return false
	_config_file.erase_section_key(SECTION_NAME, setting_name)
	return true


func remove_all_settings() -> void:
	if _config_file.has_section(SECTION_NAME):
		_config_file.erase_section(SECTION_NAME)


func get_bool(setting_name: String, default_value: bool = false) -> bool:
	return _config_file.get_value(SECTION_NAME, setting_name, default_value)


func set_bool(setting_name: String, value: bool) -> void:
	_config_file.set_value(SECTION_NAME, setting_name, value)


func get_int(setting_name: String, default_value: int = 0) -> int:
	return _config_file.get_value(SECTION_NAME, setting_name, default_value)


func set_int(setting_name: String, value: int) -> void:
	_config_file.set_value(SECTION_NAME, setting_name, value)


func get_float(setting_name: String, default_value: float = 0.0) -> float:
	return _config_file.get_value(SECTION_NAME, setting_name, default_value)


func set_float(setting_name: String, value: float) -> void:
	_config_file.set_value(SECTION_NAME, setting_name, value)


func get_string(setting_name: String, default_value: String = "") -> String:
	return _config_file.get_value(SECTION_NAME, setting_name, default_value)


func set_string(setting_name: String, value: String) -> void:
	_config_file.set_value(SECTION_NAME, setting_name, value)


func get_object(setting_name: String, default_value: Variant = null) -> Variant:
	if not has_setting(setting_name):
		return default_value

	var json := get_string(setting_name)
	if json.is_empty():
		return default_value

	var parsed: Variant = JSON.parse_string(json)
	if parsed == null:
		GFLog.warning("Setting '%s' is not valid JSON." % setting_name)
		return default_value

	return parsed


func set_object(setting_name: String, obj: Variant) -> void:
	set_string(setting_name, JSON.stringify(obj))
