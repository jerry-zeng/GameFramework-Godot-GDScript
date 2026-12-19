class_name DefaultLocalizationHelper
extends LocalizationHelperBase
## 默认本地化辅助器，解析制表符分隔的字典文本。
##
## 文本格式：每行至少 4 列，第 3 列是键名，第 4 列是翻译值；空行与 # 开头的注释行会被跳过。

const MIN_COLUMN_COUNT := 4


func get_system_language() -> Language.Value:
	return Language.from_locale(OS.get_locale())


func parse_data(manager: LocalizationManager, text: String, _user_data: Variant) -> bool:
	for line in StringExtension.split_lines(text):
		if line.is_empty() or line.begins_with("#"):
			continue

		var columns := line.split("\t")
		if columns.size() < MIN_COLUMN_COUNT:
			continue

		var key := columns[2]
		if key.is_empty():
			continue

		if not manager.add_raw_string(key, columns[3]):
			GFLog.warning("Can not add dictionary '%s', may be invalid or duplicate." % key)
			return false

	return true
