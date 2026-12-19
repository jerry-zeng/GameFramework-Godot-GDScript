class_name LocalizationManager
extends GameFrameworkModule
## 本地化管理器。

var _dictionary: Dictionary = {}
var _helper: LocalizationHelperBase
var _language: Language.Value = Language.Value.UNSPECIFIED


var language: Language.Value:
	get:
		return _language
	set(value):
		if value == Language.Value.UNSPECIFIED:
			push_error("Language is invalid.")
			return
		_language = value


var system_language: Language.Value:
	get:
		if _helper == null:
			push_error("You must set localization helper first.")
			return Language.Value.UNSPECIFIED
		return _helper.get_system_language()


var dictionary_count: int:
	get:
		return _dictionary.size()


func set_localization_helper(helper: LocalizationHelperBase) -> void:
	if helper == null:
		push_error("Localization helper is invalid.")
		return
	_helper = helper


## 解析字典文本。
func parse_data(text: String, user_data: Variant = null) -> bool:
	if _helper == null:
		push_error("You must set localization helper first.")
		return false
	return _helper.parse_data(self, text, user_data)


## 根据字典主键获取字典内容字符串，键不存在时返回 "<NoKey>键"。
## args 用于替换文本中的 {0}、{1} 等占位符。
func get_string(key: String, args: Array = []) -> String:
	var value: Variant = get_raw_string(key)
	if value == null:
		return "<NoKey>%s" % key
	return _format(value, args)


func has_raw_string(key: String) -> bool:
	if key.is_empty():
		push_error("Key is invalid.")
		return false
	return _dictionary.has(key)


## 根据字典主键获取字典值，不存在时返回 null。
func get_raw_string(key: String) -> Variant:
	if key.is_empty():
		push_error("Key is invalid.")
		return null
	return _dictionary.get(key)


func add_raw_string(key: String, value: String) -> bool:
	if key.is_empty():
		push_error("Key is invalid.")
		return false
	if _dictionary.has(key):
		return false
	_dictionary[key] = value
	return true


func remove_raw_string(key: String) -> bool:
	if key.is_empty():
		push_error("Key is invalid.")
		return false
	return _dictionary.erase(key)


func remove_all_raw_strings() -> void:
	_dictionary.clear()


func shutdown() -> void:
	_dictionary.clear()
	_helper = null


static func _format(text: String, args: Array) -> String:
	for i in args.size():
		text = text.replace("{%d}" % i, str(args[i]))
	return text
