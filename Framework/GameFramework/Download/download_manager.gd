class_name DownloadManager
extends GameFrameworkModule
## 下载管理器。

signal download_start(e: DownloadStartEventArgs)
signal download_update(e: DownloadUpdateEventArgs)
signal download_success(e: DownloadSuccessEventArgs)
signal download_failure(e: DownloadFailureEventArgs)

const ONE_MEGA_BYTES := 1024 * 1024

var _task_pool: TaskPool
var _download_counter: DownloadCounter
var _flush_size := ONE_MEGA_BYTES
var _timeout := 30.0


func _init() -> void:
	priority = 5
	_task_pool = TaskPool.new()
	_download_counter = DownloadCounter.new(1.0, 10.0)


## 获取或设置下载是否被暂停。
var paused: bool:
	get:
		return _task_pool.paused
	set(value):
		_task_pool.paused = value


var total_agent_count: int:
	get:
		return _task_pool.total_agent_count


var free_agent_count: int:
	get:
		return _task_pool.free_agent_count


var working_agent_count: int:
	get:
		return _task_pool.working_agent_count


var waiting_task_count: int:
	get:
		return _task_pool.waiting_task_count


## 获取或设置将缓冲区写入磁盘的临界大小。
var flush_size: int:
	get:
		return _flush_size
	set(value):
		_flush_size = value


## 获取或设置下载超时时长，以秒为单位。
var timeout: float:
	get:
		return _timeout
	set(value):
		_timeout = value


## 获取当前下载速度。
var current_speed: float:
	get:
		return _download_counter.current_speed


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	_task_pool.update(elapse_seconds, real_elapse_seconds)
	_download_counter.update(elapse_seconds, real_elapse_seconds)


func shutdown() -> void:
	_task_pool.shutdown()
	_download_counter.shutdown()


## 增加下载代理辅助器。
func add_download_agent_helper(download_agent_helper: DownloadAgentHelperBase) -> void:
	if download_agent_helper == null:
		push_error("Download agent helper is invalid.")
		return

	var agent := DownloadAgent.new(download_agent_helper)
	agent.on_start = _on_agent_start
	agent.on_update = _on_agent_update
	agent.on_success = _on_agent_success
	agent.on_failure = _on_agent_failure
	_task_pool.add_agent(agent)


## 根据序列编号获取下载任务的信息。
func get_download_info(serial_id: int) -> TaskInfo:
	return _task_pool.get_task_info(serial_id)


## 根据标签获取下载任务的信息。
func get_download_infos(tag: String) -> Array[TaskInfo]:
	return _task_pool.get_task_infos(tag)


## 获取所有下载任务的信息。
func get_all_download_infos() -> Array[TaskInfo]:
	return _task_pool.get_all_task_infos()


## 增加下载任务，返回序列编号，失败时返回 0。
func add_download(
	download_path: String,
	download_uri: String,
	tag: String = "",
	priority: int = TaskBase.DEFAULT_PRIORITY,
	user_data: Variant = null
) -> int:
	if download_path.is_empty():
		push_error("Download path is invalid.")
		return 0

	if download_uri.is_empty():
		push_error("Download uri is invalid.")
		return 0

	if total_agent_count <= 0:
		push_error("You must add download agent first.")
		return 0

	var download_task := DownloadTask.create(download_path, download_uri, tag, priority, _flush_size, _timeout, user_data)
	_task_pool.add_task(download_task)
	return download_task.serial_id


## 根据序列编号移除下载任务。
func remove_download(serial_id: int) -> bool:
	return _task_pool.remove_task(serial_id)


## 根据标签移除下载任务。
func remove_downloads(tag: String) -> int:
	return _task_pool.remove_tasks(tag)


## 移除所有下载任务。
func remove_all_downloads() -> int:
	return _task_pool.remove_all_tasks()


func _on_agent_start(agent: DownloadAgent) -> void:
	var task := agent.task as DownloadTask
	download_start.emit(DownloadStartEventArgs.new(task.serial_id, task.download_path, task.download_uri, agent.current_length, task.user_data))


func _on_agent_update(agent: DownloadAgent, delta_length: int) -> void:
	_download_counter.record_delta_length(delta_length)
	var task := agent.task as DownloadTask
	download_update.emit(DownloadUpdateEventArgs.new(task.serial_id, task.download_path, task.download_uri, agent.current_length, task.user_data))


func _on_agent_success(agent: DownloadAgent, _length: int) -> void:
	var task := agent.task as DownloadTask
	download_success.emit(DownloadSuccessEventArgs.new(task.serial_id, task.download_path, task.download_uri, agent.current_length, task.user_data))


func _on_agent_failure(agent: DownloadAgent, error_message: String) -> void:
	var task := agent.task as DownloadTask
	download_failure.emit(DownloadFailureEventArgs.new(task.serial_id, task.download_path, task.download_uri, error_message, task.user_data))
