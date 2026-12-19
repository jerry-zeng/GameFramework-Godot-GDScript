class_name LocalizationComponent
extends GameFrameworkComponent
## 本地化组件。

const MIN_COLUMN_COUNT := 4

@export var localization_helper: Script = DefaultLocalizationHelper

var _localization_manager: LocalizationManager
## 桥接到 TranslationServer 的翻译资源，使 Tr("key") 也能工作。
## 必须用 Translation：实测 OptimizedTranslation 在运行时 add_message 后查不到任何条目。
var _translation: Translation


## 获取或设置当前本地化语言，切换语言会重新读取字典并触发语言切换事件。
var language: Language.Value:
	get:
		return _localization_manager.language
	set(value):
		var previous := _localization_manager.language
		_localization_manager.language = value
		if _localization_manager.language == previous:
			return

		TranslationServer.set_locale(Language.get_locale(value))
		remove_all_raw_strings()
		read_data(GameFolderConstant.LOCALIZATION_FILES % Language.get_language_name(value))
		GF.event().fire(self, OnLanagueChangeEventArgs.create(value))
		GF.setting().set_int("Language", value)
		GF.setting().save_settings()


var system_language: Language.Value:
	get:
		return _localization_manager.system_language


var dictionary_count: int:
	get:
		return _localization_manager.dictionary_count


func on_init() -> void:
	super.on_init()
	_localization_manager = GameFrameworkEntry.get_module(LocalizationManager) as LocalizationManager
	if _localization_manager == null:
		GFLog.fatal("Localization manager is invalid.")
		return

	var helper := localization_helper.new() as LocalizationHelperBase
	if helper == null:
		GFLog.fatal("Localization helper is invalid.")
		return

	_localization_manager.set_localization_helper(helper)


## 从文件读取本地化字典并解析。
func read_data(data_asset_name: String) -> bool:
	var resource_component := GF.resource()
	if resource_component == null:
		GFLog.fatal("Resource component is invalid.")
		return false

	var content: Variant = resource_component.load_text(data_asset_name)
	if content == null:
		GFLog.warning("Can not load localization data from '%s'." % data_asset_name)
		return false

	GFLog.info("Load localization data from '%s'." % data_asset_name)
	return parse_data(content)


## 解析本地化字典文本，并桥接到 TranslationServer。
func parse_data(text: String) -> bool:
	_unregister_translation()
	if not _localization_manager.parse_data(text):
		return false

	_bridge_to_translation_server(text)
	return true


## 获取翻译后的字符串，键不存在时返回 "<NoKey>键"。
func get_string(key: String, args: Array = []) -> String:
	return _localization_manager.get_string(key, args)


func has_raw_string(key: String) -> bool:
	return _localization_manager.has_raw_string(key)


## 获取原始翻译值，不存在时返回 null。
func get_raw_string(key: String) -> Variant:
	return _localization_manager.get_raw_string(key)


func add_raw_string(key: String, value: String) -> bool:
	return _localization_manager.add_raw_string(key, value)


func remove_raw_string(key: String) -> bool:
	return _localization_manager.remove_raw_string(key)


func remove_all_raw_strings() -> void:
	_localization_manager.remove_all_raw_strings()
	_unregister_translation()


## 获取本地化文件夹下的所有本地化文件名（不含扩展名）。
func get_localization_file_names() -> PackedStringArray:
	# 用 DirAccess 而非文件系统扫描：打包后 res:// 位于 .pck 虚拟文件系统内，只有 DirAccess 能枚举。
	var dir := DirAccess.open(GameFolderConstant.LOCALIZATION_PATH)
	if dir == null:
		GFLog.warning("Localization folder '%s' does not exist." % GameFolderConstant.LOCALIZATION_PATH)
		return PackedStringArray()

	var names := PackedStringArray()
	for file_name in dir.get_files():
		if file_name.get_extension().to_lower() == "txt":
			names.append(file_name.get_basename())

	names.sort()
	if names.is_empty():
		GFLog.warning("No localization files found in folder '%s'." % GameFolderConstant.LOCALIZATION_PATH)
	return names


func _bridge_to_translation_server(text: String) -> void:
	if _localization_manager.language == Language.Value.UNSPECIFIED:
		return

	var locale := Language.get_locale(_localization_manager.language)
	_translation = Translation.new()
	_translation.locale = locale

	for line in StringExtension.split_lines(text):
		if line.is_empty() or line.begins_with("#"):
			continue

		var columns := line.split("\t")
		if columns.size() < MIN_COLUMN_COUNT or columns[2].is_empty():
			continue

		_translation.add_message(columns[2], columns[3])

	# 先移除可能存在的同名 Translation，防止重复注册。
	TranslationServer.remove_translation(_translation)
	TranslationServer.add_translation(_translation)
	TranslationServer.set_locale(locale)


func _unregister_translation() -> void:
	if _translation != null:
		TranslationServer.remove_translation(_translation)
		_translation = null
