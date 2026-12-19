class_name DownloadComponent
extends GameFrameworkComponent
## 下载组件。

const ONE_MEGA_BYTES := 1024 * 1024
const DEFAULT_PRIORITY := 0
const HASH_CHUNK_SIZE := 1024 * 1024

## 每个下载的等待器，按序列编号登记，避免多个下载同时完成时丢失唤醒。
class FileOperation:
	extends RefCounted

	signal completed(success: bool)

	var expected_size := 0
	var expected_hash := ""
	var on_progress: Callable

@export var download_agent_helper: Script = DefaultDownloadAgentHelper
@export var download_agent_helper_count := 3
@export var default_timeout := 30.0
@export var default_flush_size := ONE_MEGA_BYTES

var _download_manager: DownloadManager
var _event_component: EventComponent
var _instance_root: Node
var _operations: Dictionary = {}


func on_init() -> void:
	super.on_init()
	_download_manager = GameFrameworkEntry.get_module(DownloadManager) as DownloadManager
	if _download_manager == null:
		GFLog.fatal("Download manager is invalid.")

	_event_component = GameEntry.get_component(EventComponent) as EventComponent
	_download_manager.download_start.connect(_on_download_start)
	_download_manager.download_update.connect(_on_download_update)
	_download_manager.download_success.connect(_on_download_success)
	_download_manager.download_failure.connect(_on_download_failure)
	_download_manager.timeout = default_timeout
	_download_manager.flush_size = default_flush_size

	_instance_root = get_node_or_null("DownloadInstanceRoot")
	if _instance_root == null:
		_instance_root = Node.new()
		_instance_root.name = "DownloadInstanceRoot"
		add_child(_instance_root)

	for i in download_agent_helper_count:
		var helper := download_agent_helper.new() as DownloadAgentHelperBase
		if helper == null:
			GFLog.error("[DownloadComponent] Can not create download agent helper '%s'." % download_agent_helper)
			continue

		helper.name = "%s%d" % [GFScript.get_class_name(download_agent_helper), i]
		_instance_root.add_child(helper)
		_download_manager.add_download_agent_helper(helper)


func on_exit_tree() -> void:
	# 未完成的下载全部按失败完结，移除任务本身不会触发失败事件。
	for operation: FileOperation in _operations.values():
		operation.completed.emit(false)
	_operations.clear()

	if _download_manager != null:
		_download_manager.remove_all_downloads()
		_download_manager.download_start.disconnect(_on_download_start)
		_download_manager.download_update.disconnect(_on_download_update)
		_download_manager.download_success.disconnect(_on_download_success)
		_download_manager.download_failure.disconnect(_on_download_failure)
		_download_manager = null

	super.on_exit_tree()


## 获取或设置下载是否被暂停。
var paused: bool:
	get:
		return _download_manager.paused
	set(value):
		_download_manager.paused = value


var total_agent_count: int:
	get:
		return _download_manager.total_agent_count


var free_agent_count: int:
	get:
		return _download_manager.free_agent_count


var working_agent_count: int:
	get:
		return _download_manager.working_agent_count


var waiting_task_count: int:
	get:
		return _download_manager.waiting_task_count


## 获取或设置下载超时时长，以秒为单位。
var timeout: float:
	get:
		return _download_manager.timeout
	set(value):
		_download_manager.timeout = value


## 获取或设置将缓冲区写入磁盘的临界大小。
var flush_size: int:
	get:
		return _download_manager.flush_size
	set(value):
		_download_manager.flush_size = value


## 获取当前下载速度。
var current_speed: float:
	get:
		return _download_manager.current_speed


## 增加下载任务，返回序列编号，失败时返回 0。
## download_path 直接使用 Godot 路径，user:// 与 res:// 无需再做全局化转换。
func add_download(
	download_path: String,
	download_uri: String,
	tag: String = "",
	priority: int = DEFAULT_PRIORITY,
	user_data: Variant = null
) -> int:
	return _download_manager.add_download(download_path, download_uri, tag, priority, user_data)


func remove_download(serial_id: int) -> bool:
	return _download_manager.remove_download(serial_id)


func remove_downloads(tag: String) -> int:
	return _download_manager.remove_downloads(tag)


func remove_all_downloads() -> int:
	return _download_manager.remove_all_downloads()


func get_download_info(serial_id: int) -> TaskInfo:
	return _download_manager.get_download_info(serial_id)


func get_download_infos(tag: String) -> Array[TaskInfo]:
	return _download_manager.get_download_infos(tag)


func get_all_download_infos() -> Array[TaskInfo]:
	return _download_manager.get_all_download_infos()


## 下载文件到磁盘并等待结果，下载事件同时会通过全局事件推送。
## 断点续传由 .download 机制自动生效：失败保留断点文件，重试自动续传。
## expected_size 大于 0 时校验大小，expected_hash 非空时校验 SHA256，任何失败都返回 false。
func download_file_async(
	download_uri: String,
	download_path: String,
	expected_size: int = 0,
	expected_hash: String = "",
	on_progress: Callable = Callable()
) -> bool:
	var operation := FileOperation.new()
	operation.expected_size = expected_size
	operation.expected_hash = expected_hash
	operation.on_progress = on_progress

	var serial_id := add_download(download_path, download_uri)
	if serial_id <= 0:
		return false

	_operations[serial_id] = operation
	var success: bool = await operation.completed
	return success


## 取消下载任务并按失败完结对应的等待者。
func cancel_download(serial_id: int) -> bool:
	if not _download_manager.remove_download(serial_id):
		return false

	var operation := _operations.get(serial_id) as FileOperation
	if operation != null:
		_operations.erase(serial_id)
		operation.completed.emit(false)

	return true


func _on_download_start(e: DownloadStartEventArgs) -> void:
	if _event_component != null:
		_event_component.fire(self, e)


func _on_download_update(e: DownloadUpdateEventArgs) -> void:
	if _event_component != null:
		_event_component.fire(self, e)

	var operation := _operations.get(e.serial_id) as FileOperation
	if operation != null and operation.on_progress.is_valid():
		operation.on_progress.call(e.current_length, operation.expected_size if operation.expected_size > 0 else e.current_length)


func _on_download_success(e: DownloadSuccessEventArgs) -> void:
	if _event_component != null:
		_event_component.fire(self, e)

	var operation := _operations.get(e.serial_id) as FileOperation
	if operation == null:
		return

	_operations.erase(e.serial_id)
	_verify_and_complete(operation, e.download_path, e.current_length)


func _on_download_failure(e: DownloadFailureEventArgs) -> void:
	if _event_component != null:
		_event_component.fire(self, e)

	var operation := _operations.get(e.serial_id) as FileOperation
	if operation == null:
		return

	_operations.erase(e.serial_id)
	operation.completed.emit(false)


func _verify_and_complete(operation: FileOperation, download_path: String, current_length: int) -> void:
	if operation.expected_size > 0 and current_length != operation.expected_size:
		GFLog.warning("[DownloadComponent] 文件大小不匹配：'%s' 期望 %d，实际 %d" % [download_path, operation.expected_size, current_length])
		_try_delete(download_path)
		operation.completed.emit(false)
		return

	if not operation.expected_hash.is_empty():
		var actual_hash := await _compute_sha256(download_path)
		if not is_inside_tree():
			operation.completed.emit(false)
			return

		if actual_hash.to_lower() != operation.expected_hash.to_lower():
			GFLog.warning("[DownloadComponent] SHA256 校验失败：'%s'" % download_path)
			_try_delete(download_path)
			operation.completed.emit(false)
			return

	operation.completed.emit(true)


## 分块计算 SHA256，分块之间让出主线程，Web 平台不使用线程。
func _compute_sha256(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""

	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)

	while file.get_position() < file.get_length():
		context.update(file.get_buffer(HASH_CHUNK_SIZE))
		if not is_inside_tree():
			return ""

		await get_tree().process_frame

	return context.finish().hex_encode()


func _try_delete(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
