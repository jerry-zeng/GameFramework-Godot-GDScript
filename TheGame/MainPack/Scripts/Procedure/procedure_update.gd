class_name ProcedureUpdate
extends ProcedureBase
## 更新检测流程。
## 步骤：校验本地客户端 → 请求版本文件 → 比对本地 → 下载补丁包 → SHA256 校验 → 保存版本 → 加载子包。


## 待下载的子包及其下载地址。
class PackTask extends RefCounted:
	var pack: Pack
	var url: String = ""


## 强制更新对话框的等待器。
class DialogWaiter extends RefCounted:
	signal completed(retry: bool)


const MAX_RETRIES := 3
const RETRY_BASE_DELAY_SECONDS := 1.5
## 单次版本清单请求超时（秒），不依赖全局 30 秒。
const VERSION_FETCH_TIMEOUT_SECONDS := 10.0
const ONE_MEGA_BYTES := 1024 * 1024

var _loading_form: LoadingForm


func on_enter(fsm: Fsm) -> void:
	super.on_enter(fsm)

	# Package 模式不检测更新，但尝试加载本地子包（安装目录 subpackages/）
	if GF.resource().resource_mode == ResourceMode.Mode.PACKAGE:
		GFLog.info("[ProcedureUpdate] Package 模式，跳过更新检测。")
		if not GF.base().enable_editor_res_load:
			_try_load_local_subpackages()
		change_state(fsm, ProcedurePrelode)
		return

	# ── 0. 崩溃恢复检测（必须在一切之前） ──
	if HotUpdateSafetyGuard.was_last_session_crashed():
		HotUpdateSafetyGuard.enter_safe_mode()
		GFLog.warning("[ProcedureUpdate] 上次启动崩溃，本次跳过所有热更补丁。")
		change_state(fsm, ProcedurePrelode)
		return

	# 校验远程地址，没有远程地址时跳过更新检测，但仍加载已下载的本地补丁
	if _remote_url().is_empty():
		GFLog.warning("[ProcedureUpdate] 未配置 RemoteUrl，跳过更新检测。")
		var local_version := _load_local_version_from_user()
		if local_version != null:
			var damaged := _verify_local_pack_integrity(local_version)
			if damaged > 0:
				GFLog.warning("[ProcedureUpdate] 本地 %d 个文件损坏，但无法连接服务器修复。" % damaged)
			_load_downloaded_packs(local_version)
		change_state(fsm, ProcedurePrelode)
		return

	var retry := true
	while retry:
		retry = await _run_update_once(fsm)


## ── 主流程 ──

## 执行一轮更新流程，返回 true 表示用户选择重试。
func _run_update_once(fsm: Fsm) -> bool:
	_loading_form = await UIExtension.open_loading_ui_form_async(GF.ui()) as LoadingForm

	var retry := await _do_update(fsm)

	HotUpdateSafetyGuard.mark_startup_success()
	if _loading_form != null:
		GF.ui().close_ui_form(_loading_form)
		_loading_form = null

	return retry


func _do_update(fsm: Fsm) -> bool:
	# ── 1. 请求服务器版本文件 ──
	var version_url := "%s/%s" % [_remote_url().trim_suffix("/"), ResourceManager.GAME_FRAMEWORK_VERSION_DATA]
	GFLog.info("[ProcedureUpdate] 请求版本文件: %s" % version_url)
	_set_log_state("检测更新...", 0.0)

	# 先加载本地版本，用于强制更新回退判断（带完整性校验）
	var local_version_pre := ResourceManager.local_pack_version_list
	if local_version_pre == null:
		local_version_pre = NodeUtility.load_and_validate_version_list(ResourceManager.GAME_FRAMEWORK_VERSION_DATA)
	if local_version_pre != null:
		ResourceManager.local_pack_version_list = local_version_pre
	var is_force_update := local_version_pre != null and local_version_pre.force_update

	var server_version := await _fetch_version_with_retry(version_url)
	if server_version == null or not server_version.is_valid():
		if is_force_update:
			# 强制更新模式下，服务器不可达时阻塞等待
			var message := "本次为强制更新，但无法连接服务器。\n请检查网络后重试。" if local_version_pre != null and local_version_pre.force_update else "版本检测失败，请检查网络后重试。"
			return await _show_force_update_dialog(message)

		_set_log_state("版本检测失败", 100.0)
		await _delay(1.5)
		_skip_to_next(fsm)
		return false

	is_force_update = server_version.force_update
	GFLog.info("[ProcedureUpdate] 服务器版本: %s, %d 个子包" % [server_version.version, server_version.packs.size()])

	# ── 2. 版本兼容性检查 ──
	var app_version := NodeUtility.get_app_version()
	if not server_version.min_app_version.is_empty() and NodeUtility.compare_versions(app_version, server_version.min_app_version) < 0:
		GFLog.warning("[ProcedureUpdate] App 版本过低 (%s < %s)，需要去商店更新。" % [app_version, server_version.min_app_version])
		_set_log_state("请更新App版本", 100.0)
		await _delay(3.0)
		await _show_force_update_dialog("客户端版本过低，请升级客户端后再试。")
		HotUpdateSafetyGuard.mark_startup_success()
		GameEntry.shutdown(GameEntry.ShutdownType.QUIT)
		return false

	# ── 3. 加载本地版本并校验完整性 ──
	var local_version := ResourceManager.local_pack_version_list
	if local_version == null:
		local_version = NodeUtility.load_and_validate_version_list(ResourceManager.GAME_FRAMEWORK_VERSION_DATA)
	_set_log_state("校验本地数据...", 5.0)

	var damaged_count := _verify_local_pack_integrity(local_version)
	if damaged_count > 0:
		GFLog.warning("[ProcedureUpdate] 本地客户端不完整！%d 个包已损坏或丢失，将重新下载。" % damaged_count)
		_set_log_state("检测到 %d 个文件损坏,即将修复" % damaged_count, 8.0)

	# ── 4. 与服务器版本比对 ──
	var to_download := _find_packs_to_update(server_version, local_version)
	if not to_download.is_empty() and is_force_update:
		GFLog.info("[ProcedureUpdate] 本次为强制更新。")

	if to_download.is_empty():
		_load_downloaded_packs(local_version)
		change_state(fsm, ProcedurePrelode)
		GFLog.info("[ProcedureUpdate] 所有包已是最新，无需下载。")
		return false

	# ── 5. 下载更新的包 ──
	var total_size := 0
	for task: PackTask in to_download:
		total_size += task.pack.size

	# 磁盘空间预检
	var free_space := NodeUtility.get_free_disk_space(_subpack_dir())
	if free_space > 0 and free_space < total_size * 2:
		GFLog.warning("[ProcedureUpdate] 磁盘空间不足: 需要 %s, 可用 %s" % [
			StringExtension.format_bytes(total_size * 2),
			StringExtension.format_bytes(free_space),
		])
		_set_log_state("磁盘空间不足", 100.0)

		if is_force_update:
			await _delay(1.0)
			return await _show_force_update_dialog("磁盘空间不足（需要 %s），请清理后重试。" % StringExtension.format_bytes(total_size * 2))

		await _delay(2.0)
		_skip_to_next(fsm)
		return false

	GFLog.info("[ProcedureUpdate] 共 %d 个包需要更新，总计 %s，开始下载..." % [to_download.size(), StringExtension.format_bytes(total_size)])
	var downloaded := await _download_packs_with_progress(to_download)
	GFLog.info("[ProcedureUpdate] 下载完成: %d/%d" % [downloaded, to_download.size()])

	if downloaded == 0:
		if is_force_update:
			return await _show_force_update_dialog("更新下载失败，请检查网络后重试。")

		_set_log_state("下载失败，请检查网络", 100.0)
		await _delay(2.0)
		_skip_to_next(fsm)
		return false

	# ── 6. 先加载子包（验证可用） ──
	_set_log_state("加载资源...", 95.0)
	HotUpdateSafetyGuard.mark_startup_begin()

	_load_downloaded_packs(server_version)

	# ── 7. 只要发生了下载，就刷新本地数据 ──
	# 不能只在「版本号变化」时保存：若服务端版本号没变但 .pck 哈希变了
	# （如重新导出过包），重启后完整性校验会拿旧哈希比对磁盘新文件 → 判定损坏
	# → 反复重下 + 反复弹「是否重启」，形成死循环。
	if local_version != null and EasySave.exists_in_user(ResourceManager.GAME_FRAMEWORK_VERSION_DATA):
		EasySave.save_in_user(local_version.to_dict(), ResourceManager.GAME_FRAMEWORK_VERSION_DATA + ".bak")

	EasySave.save_in_user(server_version.to_dict(), ResourceManager.GAME_FRAMEWORK_VERSION_DATA)
	ResourceManager.local_pack_version_list = server_version
	GFLog.info("[ProcedureUpdate] 版本文件已保存。")

	_set_log_state("更新完成", 100.0)
	await _delay(0.5)

	await UIExtension.open_question_tips_async(
		GF.ui(),
		"更新完成，是否重启？",
		"退出",
		"确认",
		func() -> void: GameEntry.shutdown(GameEntry.ShutdownType.QUIT),
		func() -> void: GameEntry.shutdown(GameEntry.ShutdownType.RESTART)
	)
	return false


## 强制更新/阻塞对话框，显示提示信息并提供「退出游戏」与「重试」按钮。
## 返回 true 表示用户选择重试。
func _show_force_update_dialog(message: String) -> bool:
	var waiter := DialogWaiter.new()

	_set_log_state(message, 100.0)

	await UIExtension.open_question_tips_async(
		GF.ui(),
		message,
		"退出",
		"重试",
		func() -> void: waiter.completed.emit(false),
		func() -> void: waiter.completed.emit(true)
	)

	# 询问界面打开失败时不会触发回调，直接按「退出」处理，避免流程永久挂起。
	if GF.ui().get_ui_form_by_asset_name(ResourcesCollectionConstant.UI_QuestionTips) == null:
		GFLog.error("[ProcedureUpdate] 询问提示界面打开失败。")
		return false

	return await waiter.completed


## ── 版本比对 ──

## 校验本地版本中所有 .pck 文件的完整性。
## 检查：文件存在 + 大小匹配 + SHA256 匹配（大于 1MB 的文件）。
## 损坏或丢失的包从 local_version 中移除，后续会自动与服务器对齐重新下载。
## 返回损坏/丢失的包数量。
func _verify_local_pack_integrity(local_version: PackVersionList) -> int:
	GFLog.info("[ProcedureUpdate] 开始校验本地文件完整性...")
	if local_version == null or local_version.packs.is_empty():
		return 0

	var valid_packs: Array[Pack] = []
	var damaged := 0

	for pack in local_version.packs:
		if not pack.is_valid():
			continue

		var pack_path := _subpack_dir().path_join(pack.name + ".pck")
		var damage_reason := ""

		if not FileAccess.file_exists(pack_path):
			damage_reason = "文件不存在"
		else:
			var file := FileAccess.open(pack_path, FileAccess.READ)
			if file == null:
				damage_reason = "文件无法读取"
			else:
				var file_size := file.get_length()
				file.close()

				if file_size != pack.size:
					damage_reason = "大小不匹配 (期望 %d, 实际 %d)" % [pack.size, file_size]
				elif file_size > ONE_MEGA_BYTES:
					var actual_hash := NodeUtility.compute_sha256(pack_path)
					if actual_hash.to_lower() != pack.hash.to_lower():
						damage_reason = "SHA256 校验失败（文件已损坏或被修改）"

		if damage_reason.is_empty():
			valid_packs.append(pack)
			continue

		GFLog.warning("[ProcedureUpdate] 本地文件损坏: %s — %s" % [pack.name, damage_reason])
		if not EasySave.try_delete(pack_path):
			GFLog.warning("[ProcedureUpdate] 无法删除损坏文件（可能被占用）: %s" % pack_path)
		damaged += 1

	# 更新本地版本列表：只保留通过校验的
	local_version.packs = valid_packs

	if damaged > 0:
		GFLog.warning("[ProcedureUpdate] 本地完整性校验完成: %d 个损坏/丢失, %d 个完好" % [damaged, valid_packs.size()])

	return damaged


## 比对本机与服务器版本，返回需要下载的包列表（含下载地址）。
func _find_packs_to_update(server: PackVersionList, local: PackVersionList) -> Array:
	var to_download: Array = []
	if server == null or server.packs.is_empty():
		return to_download

	var local_dict := {}
	if local != null:
		for local_pack in local.packs:
			if not local_pack.name.is_empty():
				local_dict[local_pack.name] = local_pack

	var remote_base := GFPath.get_remote_path(_remote_url())

	for server_pack in server.packs:
		if not server_pack.is_valid():
			GFLog.warning("[ProcedureUpdate] 服务器版本中的包数据无效: %s" % (server_pack.name if not server_pack.name.is_empty() else "(null)"))
			continue

		var url := server_pack.url
		if url.is_empty():
			url = "%s/%s.pck" % [remote_base, server_pack.name]

		if not local_dict.has(server_pack.name):
			GFLog.info("[ProcedureUpdate] 发现新包: %s (%d bytes)" % [server_pack.name, server_pack.size])
			to_download.append(_create_pack_task(server_pack, url))
			continue

		var local_pack: Pack = local_dict[server_pack.name]
		if local_pack.hash.to_lower() != server_pack.hash.to_lower() or local_pack.size != server_pack.size:
			GFLog.info("[ProcedureUpdate] 包有更新: %s (%d→%d bytes)" % [server_pack.name, local_pack.size, server_pack.size])
			to_download.append(_create_pack_task(server_pack, url))

	return to_download


## ── 下载逻辑 ──

## 逐个下载子包，带聚合进度报告与 SHA256 校验，返回下载成功的包数量。
func _download_packs_with_progress(packs: Array) -> int:
	var total_bytes := 0
	for task: PackTask in packs:
		total_bytes += task.pack.size

	_ensure_directory(_subpack_dir())

	var per_pack_bytes: Array[int] = []
	per_pack_bytes.resize(packs.size())
	per_pack_bytes.fill(0)
	var completed_count := 0

	_set_log_state("下载中 0/%d" % packs.size(), 10.0)

	var downloaded := 0
	for i in packs.size():
		var task: PackTask = packs[i]
		var save_path := _subpack_dir().path_join(task.pack.name + ".pck")
		var slot := i
		var ok := await _download_single_pack_with_retry(task.pack, task.url, save_path, func(current_bytes: int) -> void:
			per_pack_bytes[slot] = current_bytes
			_report_aggregate_progress(per_pack_bytes, total_bytes, completed_count, packs.size()))

		per_pack_bytes[i] = task.pack.size if ok else 0
		completed_count += 1
		_report_aggregate_progress(per_pack_bytes, total_bytes, completed_count, packs.size())

		if ok:
			downloaded += 1
			GFLog.info("[ProcedureUpdate] 下载+校验成功: %s" % task.pack.name)
		else:
			GFLog.error("[ProcedureUpdate] 下载失败（已重试 %d 次）: %s" % [MAX_RETRIES, task.pack.name])

	return downloaded


## 下载单个包（含重试 + 断点续传 + SHA256 校验），经由下载组件统一下载通道。
## 失败时保留 .download 断点文件，下次重试自动续传。
func _download_single_pack_with_retry(pack: Pack, url: String, save_path: String, on_pack_bytes: Callable) -> bool:
	for attempt in MAX_RETRIES:
		if attempt > 0:
			var delay := RETRY_BASE_DELAY_SECONDS * (1 << (attempt - 1))
			GFLog.info("[ProcedureUpdate] 重试 %d/%d: %s（%.1fs 后）" % [attempt + 1, MAX_RETRIES, pack.name, delay])
			await _delay(delay)

		var ok := await GF.download().download_file_async(url, save_path, pack.size, pack.hash, func(current_bytes: int, _total_bytes: int) -> void:
			if on_pack_bytes.is_valid():
				on_pack_bytes.call(current_bytes))

		if ok:
			GFLog.info("[ProcedureUpdate] 下载+校验成功: %s,路径:%s" % [pack.name, save_path])
			return true

		GFLog.warning("[ProcedureUpdate] 下载失败 (attempt %d/%d): %s" % [attempt + 1, MAX_RETRIES, pack.name])

	return false


func _report_aggregate_progress(per_pack_bytes: Array[int], total_bytes: int, completed_count: int, pack_count: int) -> void:
	var downloaded_bytes := 0
	for value in per_pack_bytes:
		downloaded_bytes += value

	# 进度按字节加权
	var pct := 10.0
	if total_bytes > 0:
		pct = 10.0 + 80.0 * downloaded_bytes / total_bytes
	elif pack_count > 0:
		pct = 10.0 + 80.0 * completed_count / pack_count

	_set_log_state("下载中 %d/%d (%s/%s)" % [
		completed_count,
		pack_count,
		StringExtension.format_bytes(downloaded_bytes),
		StringExtension.format_bytes(total_bytes),
	], minf(pct, 90.0))


## ── 版本文件请求 ──

func _fetch_version_with_retry(version_url: String) -> PackVersionList:
	for attempt in MAX_RETRIES:
		if attempt > 0:
			await _delay(RETRY_BASE_DELAY_SECONDS * (1 << (attempt - 1)))

		var result := await GF.web_request().send_request_async(version_url, "", VERSION_FETCH_TIMEOUT_SECONDS)
		if not _is_http_success(result):
			_set_log_state("版本文件请求失败(再次尝试:%d/%d)" % [attempt + 1, MAX_RETRIES], 0.0)
			GFLog.warning("[ProcedureUpdate] 版本文件请求失败 (attempt %d/%d, HTTP %d)" % [
				attempt + 1,
				MAX_RETRIES,
				result.response_code if result != null else 0,
			])
			continue

		var version := PackVersionList.from_json(result.body.get_string_from_utf8())
		if version == null:
			GFLog.warning("[ProcedureUpdate] 版本 JSON 解析为 null (attempt %d/%d)" % [attempt + 1, MAX_RETRIES])
			continue

		# 校验服务器版本清单完整性
		var validate_error := version.validate()
		if not validate_error.is_empty():
			GFLog.warning("[ProcedureUpdate] 服务器版本数据校验失败: %s (attempt %d/%d)" % [validate_error, attempt + 1, MAX_RETRIES])
			continue

		return version

	return null


## ── 子包加载 ──

## 加载已下载的 .pck 子包。
## 先加载 Config 类型（Luban/本地化），再加载 Resource 类型（场景/贴图）。
## 加载前大小校验，对大文件做 SHA256 重校验。
func _load_downloaded_packs(version: PackVersionList) -> void:
	if version == null or version.packs.is_empty():
		return

	# 先 Config 后 Resource，确保场景加载时配置已就绪
	var ordered: Array[Pack] = []
	for pack in version.packs:
		if pack.type == PackVersionList.PackType.CONFIG:
			ordered.append(pack)
	for pack in version.packs:
		if pack.type != PackVersionList.PackType.CONFIG:
			ordered.append(pack)

	var loaded := 0
	var failed := 0

	for pack in ordered:
		if not pack.is_valid():
			continue

		var pack_path := _subpack_dir().path_join(pack.name + ".pck")
		if not FileAccess.file_exists(pack_path):
			GFLog.warning("[ProcedureUpdate] 子包不存在，跳过: %s" % pack_path)
			failed += 1
			continue

		# 大小校验
		var file := FileAccess.open(pack_path, FileAccess.READ)
		if file == null:
			GFLog.warning("[ProcedureUpdate] 子包无法读取，跳过: %s" % pack.name)
			failed += 1
			continue

		var file_size := file.get_length()
		file.close()

		if file_size != pack.size:
			GFLog.warning("[ProcedureUpdate] 子包大小不匹配(%d)，可能已损坏，跳过: %s" % [file_size, pack.name])
			if not EasySave.try_delete(pack_path):
				GFLog.warning("[ProcedureUpdate] 无法删除损坏文件（可能被占用）: %s" % pack_path)
			failed += 1
			continue

		# 对大文件做 SHA256 重校验，防御磁盘静默损坏
		if file_size > ONE_MEGA_BYTES:
			var actual_hash := NodeUtility.compute_sha256(pack_path)
			if actual_hash.to_lower() != pack.hash.to_lower():
				GFLog.warning("[ProcedureUpdate] SHA256 重校验失败，文件可能损坏: %s" % pack.name)
				if not EasySave.try_delete(pack_path):
					GFLog.warning("[ProcedureUpdate] 无法删除损坏文件（可能被占用）: %s" % pack_path)
				failed += 1
				continue

		if ProjectSettings.load_resource_pack(pack_path):
			loaded += 1
			GFLog.info("[ProcedureUpdate] 子包加载成功: %s (%d)" % [pack.name, pack.type])
		else:
			GFLog.warning("[ProcedureUpdate] 子包加载失败: %s" % pack_path)
			failed += 1

	# 清理不属于当前版本的废弃 .pck
	_clean_stale_packs(version)

	# 如果有包加载失败，回退版本文件
	if failed > 0:
		GFLog.warning("[ProcedureUpdate] %d 个子包加载失败，回退版本文件。" % failed)
		_rollback_version_file()

	GFLog.info("[ProcedureUpdate] 子包加载完成: %d/%d (失败: %d)" % [loaded, version.packs.size(), failed])


## 清理磁盘上不在版本清单中的废弃 .pck 文件。
func _clean_stale_packs(version: PackVersionList) -> void:
	var subpack_dir := _subpack_dir()
	if not DirAccess.dir_exists_absolute(subpack_dir):
		return

	var valid_names := {}
	for pack in version.packs:
		if pack.is_valid():
			valid_names[pack.name + ".pck"] = true

	for file_name in DirAccess.get_files_at(subpack_dir):
		if not file_name.ends_with(".pck") or valid_names.has(file_name):
			continue

		var file_path := subpack_dir.path_join(file_name)
		GFLog.info("[ProcedureUpdate] 清理废弃子包: %s" % file_name)
		if not EasySave.try_delete(file_path):
			GFLog.warning("[ProcedureUpdate] 无法删除废弃包（可能被占用）: %s" % file_path)


## 回退版本文件到备份。
func _rollback_version_file() -> void:
	var version_path := ProjectSettings.globalize_path("user://").path_join(ResourceManager.GAME_FRAMEWORK_VERSION_DATA)
	var backup_path := version_path + ".bak"

	if not FileAccess.file_exists(backup_path):
		return

	EasySave.try_delete(version_path)
	if DirAccess.rename_absolute(backup_path, version_path) == OK:
		GFLog.info("[ProcedureUpdate] 已自动回退到上一版本。")
	else:
		GFLog.error("[ProcedureUpdate] 版本回退失败。")


## ── 工具方法 ──

## Package 模式下尝试加载安装目录中的本地子包。
## 读取子包目录下的版本清单，加载所有 .pck。失败不阻塞启动。
func _try_load_local_subpackages() -> void:
	var manifest_path := _subpack_dir().path_join(ResourceManager.GAME_FRAMEWORK_VERSION_DATA)
	if not FileAccess.file_exists(manifest_path):
		GFLog.info("[ProcedureUpdate] 本地子包清单不存在，跳过: %s" % manifest_path)
		return

	GFLog.info("[ProcedureUpdate] 检测到本地子包清单，尝试加载: %s" % manifest_path)

	var local_version := PackVersionList.from_json(FileAccess.get_file_as_string(manifest_path))
	if local_version == null:
		GFLog.warning("[ProcedureUpdate] 本地子包清单解析为 null")
		return

	var validate_error := local_version.validate()
	if not validate_error.is_empty():
		GFLog.warning("[ProcedureUpdate] 本地子包清单校验失败: %s" % validate_error)
		return

	ResourceManager.local_pack_version_list = local_version
	_load_downloaded_packs(local_version)


func _skip_to_next(fsm: Fsm) -> void:
	# 尝试加载已存在的本地版本（优先使用缓存的统一版本，带完整性校验）
	var local := ResourceManager.local_pack_version_list
	if local == null:
		local = NodeUtility.load_and_validate_version_list(ResourceManager.GAME_FRAMEWORK_VERSION_DATA)
	if local != null:
		ResourceManager.local_pack_version_list = local
		_load_downloaded_packs(local)

	change_state(fsm, ProcedurePrelode)


func _load_local_version_from_user() -> PackVersionList:
	var raw: Variant = EasySave.load_from_user(ResourceManager.GAME_FRAMEWORK_VERSION_DATA)
	if raw is Dictionary:
		return PackVersionList.from_dict(raw)

	return null


func _is_http_success(result: WebRequestCompleteEventArgs) -> bool:
	if result == null:
		return false
	if result.result == -1 and result.response_code == 0:
		return false
	if result.response_code != 200 or result.result != OK:
		return false
	if result.body.is_empty():
		return false

	return true


## 热更补丁存储目录。
## 自动选择：配置优先 → 游戏目录（可写时） → user:// 回退
func _subpack_dir() -> String:
	var update_setting := GF.resource().update_setting_res
	var custom_path := update_setting.hot_update_path if update_setting != null else ""
	if not custom_path.is_empty():
		_ensure_directory(custom_path)
		return custom_path

	# 游戏安装目录（大多数 PC 游戏不装在受保护目录）
	var exe_dir := ""
	if OS.has_feature("editor"):
		exe_dir = ProjectSettings.globalize_path("res://") + "../../Godot"
	else:
		exe_dir = OS.get_executable_path().get_base_dir()

	if not exe_dir.is_empty():
		var game_subpack_dir := exe_dir.path_join(ResourceManager.SUB_PACK)
		if _is_directory_writable(game_subpack_dir):
			return game_subpack_dir

	# 回退 user://（一定能写）
	var user_subpack_dir := ProjectSettings.globalize_path("user://").path_join(ResourceManager.SUB_PACK)
	_ensure_directory(user_subpack_dir)
	return user_subpack_dir


func _is_directory_writable(path: String) -> bool:
	_ensure_directory(path)

	var test_file := path.path_join(".write_test")
	var file := FileAccess.open(test_file, FileAccess.WRITE)
	if file == null:
		return false

	file.store_string(" ")
	file.close()
	DirAccess.remove_absolute(test_file)
	return true


func _ensure_directory(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		DirAccess.make_dir_recursive_absolute(path)


func _remote_url() -> String:
	var update_setting := GF.resource().update_setting_res
	return update_setting.remote_url if update_setting != null else ""


func _set_log_state(log_state: String, progress: float) -> void:
	if _loading_form != null:
		_loading_form.set_log_state(log_state, progress)


func _create_pack_task(pack: Pack, url: String) -> PackTask:
	var task := PackTask.new()
	task.pack = pack
	task.url = url
	return task


static func _delay(seconds: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.create_timer(seconds, true, false, true).timeout
