class_name EasySave
extends RefCounted
## JSON 存档读写。
##
## GDScript 没有反射，无法像 Newtonsoft 那样按类型自动序列化，
## 因此读写的数据都是 Dictionary 或 Array。

const USER_DIR := "user://"
const PROJECT_DIR := "res://"


static func try_save(data: Variant, file_path: String) -> bool:
	return _write_text(file_path, JSON.stringify(data, "  "))


static func load_or_default(file_path: String) -> Variant:
	var text: Variant = _read_text(file_path)
	if text == null:
		return null

	var json := JSON.new()
	if json.parse(text) != OK:
		push_error("[EasySave] 加载失败: %s — %s" % [file_path, json.get_error_message()])
		return null

	return json.data


static func try_delete(file_path: String) -> bool:
	if not FileAccess.file_exists(file_path):
		return false

	var error := DirAccess.remove_absolute(file_path)
	if error != OK:
		push_error("[EasySave] 删除失败: %s — %s" % [file_path, error_string(error)])
		return false

	return true


static func file_exists(file_path: String) -> bool:
	return FileAccess.file_exists(file_path)


## ── user:// 便捷方法 ──────────────────────────────────────────

static func save_in_user(data: Variant, file_name: String, encrypt: bool = false, key: String = "", salt: String = "") -> bool:
	var text := JSON.stringify(data, "  ")
	if encrypt:
		text = Rijindael.encrypt(text, key, salt)
		if text.is_empty():
			return false

	return _write_text(USER_DIR.path_join(file_name), text)


static func load_from_user(file_name: String, encrypt: bool = false, key: String = "", salt: String = "") -> Variant:
	var file_path := USER_DIR.path_join(file_name)
	var text: Variant = _read_text(file_path)
	if text == null:
		return null

	if encrypt:
		text = Rijindael.decrypt(text, key, salt)
		if text.is_empty():
			return null

	var json := JSON.new()
	if json.parse(text) != OK:
		push_error("[EasySave] 加载失败: %s — %s" % [file_path, json.get_error_message()])
		return null

	return json.data


static func delete_in_user(file_name: String) -> bool:
	return try_delete(USER_DIR.path_join(file_name))


static func exists_in_user(file_name: String) -> bool:
	return file_exists(USER_DIR.path_join(file_name))


## ── res:// 便捷方法 ──────────────────────────────────────────

static func save_in_project(data: Variant, file_name: String) -> bool:
	return _write_text(PROJECT_DIR.path_join(file_name), JSON.stringify(data, "  "))


static func load_from_project(file_name: String) -> Variant:
	return load_or_default(PROJECT_DIR.path_join(file_name))


static func delete_in_project(file_name: String) -> bool:
	return try_delete(PROJECT_DIR.path_join(file_name))


static func exists_in_project(file_name: String) -> bool:
	return file_exists(PROJECT_DIR.path_join(file_name))


static func _write_text(file_path: String, text: String) -> bool:
	var directory := file_path.get_base_dir()
	if not directory.is_empty() and not DirAccess.dir_exists_absolute(directory):
		var make_error := DirAccess.make_dir_recursive_absolute(directory)
		if make_error != OK:
			push_error("[EasySave] 保存失败: %s — %s" % [file_path, error_string(make_error)])
			return false

	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		push_error("[EasySave] 保存失败: %s — %s" % [file_path, error_string(FileAccess.get_open_error())])
		return false

	file.store_string(text)
	return true


static func _read_text(file_path: String) -> Variant:
	if not FileAccess.file_exists(file_path):
		return null

	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		push_error("[EasySave] 加载失败: %s — %s" % [file_path, error_string(FileAccess.get_open_error())])
		return null

	return file.get_as_text()
