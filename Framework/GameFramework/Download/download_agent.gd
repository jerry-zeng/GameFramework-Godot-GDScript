class_name DownloadAgent
extends TaskAgent
## 下载代理，负责把下载代理辅助器收到的数据落盘，并处理续传与收尾。

const DOWNLOAD_FILE_EXTENSION := ".download"

var helper: DownloadAgentHelperBase
## 签名：func(agent: DownloadAgent)
var on_start: Callable
## 签名：func(agent: DownloadAgent, delta_length: int)
var on_update: Callable
## 签名：func(agent: DownloadAgent, length: int)
var on_success: Callable
## 签名：func(agent: DownloadAgent, error_message: String)
var on_failure: Callable

var _file: FileAccess
var _wait_flush_size := 0
var _wait_time := 0.0
var _start_length := 0
var _downloaded_length := 0
var _saved_length := 0


func _init(p_helper: DownloadAgentHelperBase) -> void:
	helper = p_helper


func initialize() -> void:
	helper.download_agent_helper_update_bytes.connect(_on_helper_update_bytes)
	helper.download_agent_helper_update_length.connect(_on_helper_update_length)
	helper.download_agent_helper_complete.connect(_on_helper_complete)
	helper.download_agent_helper_error.connect(_on_helper_error)


## 获取已经等待时间。
var wait_time: float:
	get:
		return _wait_time


## 获取开始下载时已经存在的大小。
var start_length: int:
	get:
		return _start_length


## 获取本次已经下载的大小。
var downloaded_length: int:
	get:
		return _downloaded_length


## 获取当前的大小。
var current_length: int:
	get:
		return _start_length + _downloaded_length


## 获取已经存盘的大小。
var saved_length: int:
	get:
		return _saved_length


## 轮询代理，负责超时检测，timeout 为 0 或负数表示不超时。
func update(_elapse_seconds: float, real_elapse_seconds: float) -> void:
	var download_task := task as DownloadTask
	if download_task.status != DownloadTaskStatus.Status.DOING or download_task.timeout <= 0.0:
		return

	_wait_time += real_elapse_seconds
	if _wait_time >= download_task.timeout:
		_on_helper_error(false, "Timeout.")


func shutdown() -> void:
	reset()
	helper.download_agent_helper_update_bytes.disconnect(_on_helper_update_bytes)
	helper.download_agent_helper_update_length.disconnect(_on_helper_update_length)
	helper.download_agent_helper_complete.disconnect(_on_helper_complete)
	helper.download_agent_helper_error.disconnect(_on_helper_error)


func start(p_task: TaskBase) -> StartTaskStatus.Status:
	task = p_task
	_wait_time = 0.0
	_wait_flush_size = 0

	var download_task := task as DownloadTask
	download_task.status = DownloadTaskStatus.Status.DOING

	var download_file := download_task.download_path + DOWNLOAD_FILE_EXTENSION
	if FileAccess.file_exists(download_file):
		_file = FileAccess.open(download_file, FileAccess.READ_WRITE)
		if _file == null:
			return _start_failed("Open download file '%s' failed: %s" % [download_file, error_string(FileAccess.get_open_error())])

		_file.seek_end()
		_start_length = _file.get_length()
		_saved_length = _start_length
		_downloaded_length = 0
	else:
		var directory := download_task.download_path.get_base_dir()
		if not directory.is_empty() and not DirAccess.dir_exists_absolute(directory):
			var error := DirAccess.make_dir_recursive_absolute(directory)
			if error != OK:
				return _start_failed("Make directory '%s' failed: %s" % [directory, error_string(error)])

		_file = FileAccess.open(download_file, FileAccess.WRITE)
		if _file == null:
			return _start_failed("Create download file '%s' failed: %s" % [download_file, error_string(FileAccess.get_open_error())])

		_start_length = 0
		_saved_length = 0
		_downloaded_length = 0

	if on_start.is_valid():
		on_start.call(self)

	helper.download(download_task.download_uri, download_task.user_data, _start_length if _start_length > 0 else -1, -1)
	return StartTaskStatus.Status.CAN_RESUME


func reset() -> void:
	helper.reset()
	_close_file()
	task = null
	_wait_flush_size = 0
	_wait_time = 0.0
	_start_length = 0
	_downloaded_length = 0
	_saved_length = 0


func _start_failed(error_message: String) -> StartTaskStatus.Status:
	_on_helper_error(false, error_message)
	return StartTaskStatus.Status.UNKNOWN_ERROR


func _close_file() -> void:
	if _file != null:
		_file.close()
		_file = null


func _on_helper_update_bytes(bytes: PackedByteArray, offset: int, length: int) -> void:
	if task == null or task.done:
		return

	_wait_time = 0.0

	var download_task := task as DownloadTask
	_file.store_buffer(bytes.slice(offset, offset + length))
	var error := _file.get_error()
	if error != OK:
		_on_helper_error(false, "Write download file failed: %s" % error_string(error))
		return

	_wait_flush_size += length
	_saved_length += length

	if _wait_flush_size >= download_task.flush_size:
		_file.flush()
		_wait_flush_size = 0


func _on_helper_update_length(delta_length: int) -> void:
	if task == null or task.done:
		return

	_wait_time = 0.0
	_downloaded_length += delta_length

	if on_update.is_valid():
		on_update.call(self, delta_length)


func _on_helper_complete(length: int) -> void:
	if task == null or task.done:
		return

	_wait_time = 0.0
	_downloaded_length = length

	if _saved_length != current_length:
		# 落盘字节数与下载长度不一致，残留的 .download 文件不可信，直接丢弃。
		_on_helper_error(true, "Internal download error.")
		return

	var download_task := task as DownloadTask
	helper.reset()
	_close_file()

	if FileAccess.file_exists(download_task.download_path):
		DirAccess.remove_absolute(download_task.download_path)

	var error := DirAccess.rename_absolute(download_task.download_path + DOWNLOAD_FILE_EXTENSION, download_task.download_path)
	if error != OK:
		_on_helper_error(true, "Move download file failed: %s" % error_string(error))
		return

	WebPersistence.sync(download_task.download_path)
	download_task.status = DownloadTaskStatus.Status.DONE

	if on_success.is_valid():
		on_success.call(self, length)

	download_task.done = true


func _on_helper_error(delete_downloading: bool, error_message: String) -> void:
	if task == null or task.done:
		return

	var download_task := task as DownloadTask
	helper.reset()
	_close_file()

	if delete_downloading:
		DirAccess.remove_absolute(download_task.download_path + DOWNLOAD_FILE_EXTENSION)

	download_task.status = DownloadTaskStatus.Status.ERROR

	if on_failure.is_valid():
		on_failure.call(self, error_message)

	download_task.done = true
