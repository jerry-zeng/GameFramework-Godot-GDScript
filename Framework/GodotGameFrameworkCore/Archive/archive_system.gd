class_name ArchiveSystem
extends RefCounted
## 存档系统，按「目录 + 数据」两级结构读写存档。
##
## C# 版是泛型类 ArchiveSystem<T, U>，GDScript 没有泛型，
## 因此改为在构造时传入目录类与数据类的脚本对象。
## 目录类需继承 ArchiveCatalogue，数据类需继承 ArchiveData。

var catalogues: Array[ArchiveCatalogue] = []
var current_catalogue: ArchiveCatalogue
var current_data: ArchiveData

var _catalogue_class: GDScript
var _data_class: GDScript
var _setting: ArchiveSetting


func _init(catalogue_class: GDScript, data_class: GDScript, setting: ArchiveSetting) -> void:
	_catalogue_class = catalogue_class
	_data_class = data_class
	_setting = setting


## 创建新存档并保存。
## 单位ID取秒级时间戳，同一秒内连续新建的存档会共用同一个ID并互相覆盖数据。
func save() -> void:
	var catalogue: ArchiveCatalogue = _catalogue_class.new()
	catalogue.unit_id = int(Time.get_unix_time_from_system())
	catalogues.append(catalogue)

	var data: ArchiveData = _data_class.new()
	data.unit_id = catalogue.unit_id
	current_catalogue = catalogue
	current_data = data

	var catalogue_saved := _save_catalogues()
	var data_saved := _save_data(data)

	if catalogue_saved and data_saved:
		GFLog.info("[ArchiveSystem]存档数据成功，单位ID%d" % catalogue.unit_id)
	else:
		GFLog.error("[ArchiveSystem]存档数据失败，单位ID%d" % catalogue.unit_id)


## 将当前数据保存到已有存档条目。
func save_to(unit_id: int) -> void:
	var catalogue := _find_catalogue(unit_id)
	if catalogue == null:
		GFLog.error("[ArchiveSystem]存档目录中不存在该单位ID%d" % unit_id)
		return

	if current_data == null:
		GFLog.error("[ArchiveSystem]当前没有数据可保存，单位ID%d" % unit_id)
		return

	current_catalogue = catalogue
	if _save_data(current_data):
		GFLog.info("[ArchiveSystem]保存存档数据成功，单位ID%d" % catalogue.unit_id)
	else:
		GFLog.error("[ArchiveSystem]保存存档数据失败，单位ID%d" % catalogue.unit_id)


## 覆盖当前存档数据。
func overwrite() -> void:
	if current_catalogue == null:
		GFLog.error("[ArchiveSystem]当前没有激活的存档，无法覆盖")
		return
	save_to(current_catalogue.unit_id)


## 加载或者初始化存档数据，默认加载最新存档。
## 仅当文件不存在时才新建存档；文件存在但读取失败时拒绝覆盖，避免吞掉玩家数据。
func load() -> void:
	var catalogue_path := _catalogue_path()

	# 文件不存在 → 首次存档
	if not EasySave.exists_in_user(catalogue_path):
		save()
		return

	var loaded := _load_catalogues(catalogue_path)
	if loaded == null or loaded.is_empty():
		GFLog.error("[ArchiveSystem] 存档存在但读取失败，已拒绝覆盖。请检查密钥/盐值是否变更或存档是否损坏。")
		return

	catalogues = loaded
	current_catalogue = catalogues[catalogues.size() - 1]
	current_data = _load_data(current_catalogue.unit_id)

	if current_data == null:
		GFLog.error("[ArchiveSystem]加载存档数据失败，单位ID%d" % current_catalogue.unit_id)
	else:
		GFLog.info("[ArchiveSystem]加载存档数据成功，单位ID%d" % current_catalogue.unit_id)


## 按单位ID加载存档数据。
func load_unit(unit_id: int) -> void:
	if catalogues.is_empty():
		GFLog.error("[ArchiveSystem]存档目录为空，请先调用 load() 初始化")
		return

	var catalogue := _find_catalogue(unit_id)
	if catalogue == null:
		GFLog.error("[ArchiveSystem]存档目录中不存在该单位ID%d" % unit_id)
		return

	current_catalogue = catalogue
	current_data = _load_data(unit_id)

	if current_data == null:
		GFLog.error("[ArchiveSystem]存档数据中不存在该单位ID%d" % unit_id)
	else:
		GFLog.info("[ArchiveSystem]加载存档数据成功，单位ID%d" % unit_id)


## 删除指定存档。
func delete_unit(unit_id: int) -> void:
	if catalogues.is_empty():
		GFLog.error("[ArchiveSystem]存档目录为空，无法删除")
		return

	var catalogue := _find_catalogue(unit_id)
	if catalogue == null:
		GFLog.error("[ArchiveSystem]存档目录中不存在该单位ID%d" % unit_id)
		return

	catalogues.erase(catalogue)

	# 如果删除的是当前活跃的存档，重置 current_catalogue 和 current_data
	if current_catalogue != null and current_catalogue.unit_id == unit_id:
		current_catalogue = catalogues[catalogues.size() - 1] if not catalogues.is_empty() else null
		current_data = null

	EasySave.delete_in_user(_data_path(unit_id))
	_save_catalogues()

	GFLog.info("[ArchiveSystem]删除存档成功，单位ID%d" % unit_id)


func _find_catalogue(unit_id: int) -> ArchiveCatalogue:
	for catalogue in catalogues:
		if catalogue.unit_id == unit_id:
			return catalogue
	return null


func _catalogue_path() -> String:
	return "%s/Catalogue.sav" % _setting.folder


func _data_path(unit_id: int) -> String:
	return "%s/Data/%d.sav" % [_setting.folder, unit_id]


func _save_catalogues() -> bool:
	var list := []
	for catalogue in catalogues:
		list.append(catalogue.to_dict())
	return EasySave.save_in_user(list, _catalogue_path(), _setting.enable_aes_encryption, _setting.key, _setting.salt)


func _save_data(data: ArchiveData) -> bool:
	return EasySave.save_in_user(data.to_dict(), _data_path(data.unit_id), _setting.enable_aes_encryption, _setting.key, _setting.salt)


func _load_catalogues(file_name: String) -> Array[ArchiveCatalogue]:
	var raw: Variant = EasySave.load_from_user(file_name, _setting.enable_aes_encryption, _setting.key, _setting.salt)
	if not raw is Array:
		return []

	var result: Array[ArchiveCatalogue] = []
	for item: Variant in raw:
		if not item is Dictionary:
			return []
		var catalogue: ArchiveCatalogue = _catalogue_class.new()
		catalogue.from_dict(item)
		result.append(catalogue)
	return result


func _load_data(unit_id: int) -> ArchiveData:
	var raw: Variant = EasySave.load_from_user(_data_path(unit_id), _setting.enable_aes_encryption, _setting.key, _setting.salt)
	if not raw is Dictionary:
		return null

	var data: ArchiveData = _data_class.new()
	data.from_dict(raw)
	return data
