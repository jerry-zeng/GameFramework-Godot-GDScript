class_name HotUpdateSafetyGuard
extends RefCounted
## 热更安全守护。
## 通过在 user:// 下写入标记文件，检测「上次启动是否崩溃」，防止坏的热更补丁导致无限崩溃循环。
##
## 状态机：
##   .startup_lock 存在 + .startup_ok 不存在 → 上次崩溃 → 安全模式
##   .startup_lock 不存在 + .startup_ok 存在 → 上次正常
##   两者都不存在 → 首次启动

const LOCK_FILE_NAME := ".hotupdate_startup_lock"
const OK_FILE_NAME := ".hotupdate_startup_ok"


## 检测上次启动是否因热更崩溃。
## 应在 ProcedureUpdate 最开始时调用。
## 返回 true 表示上次崩溃了，本次应跳过所有热更补丁。
static func was_last_session_crashed() -> bool:
	var lock_exists := FileAccess.file_exists(_lock_path())
	var ok_exists := FileAccess.file_exists(_ok_path())

	if lock_exists and not ok_exists:
		Log.warning("[HotUpdateSafety] 检测到上次启动未完成（可能崩溃），进入安全模式。")
		return true

	return false


## 进入安全模式：清除崩溃标记，回退版本文件，跳过本次热更。
static func enter_safe_mode() -> void:
	_try_delete(_lock_path())

	var version_path := _user_dir().path_join(ResourceManager.GAME_FRAMEWORK_VERSION_DATA)
	var backup_path := version_path + ".bak"

	if FileAccess.file_exists(backup_path):
		_try_delete(version_path)
		if DirAccess.rename_absolute(backup_path, version_path) == OK:
			Log.info("[HotUpdateSafety] 已回退版本文件到上一版本。")
		else:
			Log.error("[HotUpdateSafety] 安全模式恢复失败: 回退版本文件失败。")
	else:
		# 没有备份 → 直接删掉版本文件，使用内置版本。
		_try_delete(version_path)
		Log.info("[HotUpdateSafety] 无备份，已清除版本文件，使用内置版本。")


## 标记「开始加载热更补丁」。
## 应在 ProcedureUpdate 开始加载子包前调用。
static func mark_startup_begin() -> void:
	_try_delete(_ok_path())

	if _write_text(_lock_path(), Time.get_datetime_string_from_system(true)):
		Log.info("[HotUpdateSafety] 启动锁已写入。")
	else:
		Log.error("[HotUpdateSafety] 写入启动锁失败。")


## 标记「启动成功，游戏已进入可玩状态」。
## 应在游戏主流程开始后调用（如 ProcedureGame.on_enter）。
static func mark_startup_success() -> void:
	_try_delete(_lock_path())

	if _write_text(_ok_path(), Time.get_datetime_string_from_system(true)):
		Log.info("[HotUpdateSafety] 启动成功标记已写入。")
	else:
		Log.error("[HotUpdateSafety] 写入成功标记失败。")


static func _user_dir() -> String:
	return ProjectSettings.globalize_path("user://")


static func _lock_path() -> String:
	return _user_dir().path_join(LOCK_FILE_NAME)


static func _ok_path() -> String:
	return _user_dir().path_join(OK_FILE_NAME)


static func _write_text(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false

	file.store_string(text)
	file.close()
	return true


static func _try_delete(path: String) -> void:
	if FileAccess.file_exists(path):
		# 删除失败不阻塞启动。
		DirAccess.remove_absolute(path)
