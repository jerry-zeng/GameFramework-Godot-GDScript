class_name SettingHelper
extends RefCounted
## 游戏配置辅助器基类。子类必须重写全部方法。


func load_settings() -> bool:
	push_error("SettingHelper.load_settings is not implemented.")
	return false


func save_settings() -> bool:
	push_error("SettingHelper.save_settings is not implemented.")
	return false


func get_all_setting_names() -> PackedStringArray:
	push_error("SettingHelper.get_all_setting_names is not implemented.")
	return PackedStringArray()


func has_setting(_setting_name: String) -> bool:
	push_error("SettingHelper.has_setting is not implemented.")
	return false


func remove_setting(_setting_name: String) -> bool:
	push_error("SettingHelper.remove_setting is not implemented.")
	return false


func remove_all_settings() -> void:
	push_error("SettingHelper.remove_all_settings is not implemented.")


func get_bool(_setting_name: String, _default_value: bool = false) -> bool:
	push_error("SettingHelper.get_bool is not implemented.")
	return _default_value


func set_bool(_setting_name: String, _value: bool) -> void:
	push_error("SettingHelper.set_bool is not implemented.")


func get_int(_setting_name: String, _default_value: int = 0) -> int:
	push_error("SettingHelper.get_int is not implemented.")
	return _default_value


func set_int(_setting_name: String, _value: int) -> void:
	push_error("SettingHelper.set_int is not implemented.")


func get_float(_setting_name: String, _default_value: float = 0.0) -> float:
	push_error("SettingHelper.get_float is not implemented.")
	return _default_value


func set_float(_setting_name: String, _value: float) -> void:
	push_error("SettingHelper.set_float is not implemented.")


func get_string(_setting_name: String, _default_value: String = "") -> String:
	push_error("SettingHelper.get_string is not implemented.")
	return _default_value


func set_string(_setting_name: String, _value: String) -> void:
	push_error("SettingHelper.set_string is not implemented.")


## 读取对象，返回 JSON 解析后的 Variant（Dictionary 或 Array）。
## 调用方需要自行用数据类的 from_dict 还原为强类型对象。
func get_object(_setting_name: String, _default_value: Variant = null) -> Variant:
	push_error("SettingHelper.get_object is not implemented.")
	return _default_value


## 写入对象，obj 需为可被 JSON.stringify 序列化的数据。
func set_object(_setting_name: String, _obj: Variant) -> void:
	push_error("SettingHelper.set_object is not implemented.")
