class_name LocalizationHelperBase
extends RefCounted
## 本地化辅助器基类。子类必须重写全部方法。


## 获取系统语言。
func get_system_language() -> Language.Value:
	push_error("LocalizationHelperBase.get_system_language is not implemented.")
	return Language.Value.UNSPECIFIED


## 解析字典文本，通过 manager.add_raw_string 写入条目。
func parse_data(_manager: LocalizationManager, _text: String, _user_data: Variant) -> bool:
	push_error("LocalizationHelperBase.parse_data is not implemented.")
	return false
