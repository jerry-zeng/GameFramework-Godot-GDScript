class_name LoadBinaryAgent
extends TaskAgent
## 二进制加载代理。异步读取由资源加载辅助器负责，代理每帧轮询结果。

var _helper: ResourceLoadHelperBase
var _path := ""
var _serial_id := 0
var _result: Variant = null
var _error := ""
var _finished := false


func _init(resource_load_helper: ResourceLoadHelperBase) -> void:
	_helper = resource_load_helper


func reset() -> void:
	_path = ""
	_serial_id = 0
	_result = null
	_error = ""
	_finished = false
	task = null


func start(p_task: TaskBase) -> StartTaskStatus.Status:
	task = p_task
	var binary_task := task as LoadBinaryTask
	_path = binary_task.path
	_serial_id = binary_task.serial_id
	_result = null
	_error = ""
	_finished = false

	if _helper == null:
		_error = "Resource load helper is invalid."
		_finished = true
		return StartTaskStatus.Status.CAN_RESUME

	_helper.load_binary_async(_path, _on_loaded, _on_failed)
	return StartTaskStatus.Status.CAN_RESUME


func update(_elapse_seconds: float, _real_elapse_seconds: float) -> void:
	if task == null or not _finished:
		return

	var binary_task := task as LoadBinaryTask
	binary_task.done = true
	_path = ""

	if not _error.is_empty():
		if binary_task.callbacks.on_failure.is_valid():
			binary_task.callbacks.on_failure.call(binary_task.path, LoadResourceStatus.Status.ASSET_ERROR, _error, binary_task.user_data)
	else:
		if binary_task.callbacks.on_success.is_valid():
			binary_task.callbacks.on_success.call(binary_task.path, _result, 0.0, binary_task.user_data)


func _on_loaded(bytes: Variant) -> void:
	# 代理可能已被重置并接手新任务，迟到的结果必须丢弃。
	if task == null or task.serial_id != _serial_id:
		return
	_result = bytes
	_finished = true


func _on_failed(error_message: String) -> void:
	if task == null or task.serial_id != _serial_id:
		return
	_error = error_message
	_finished = true
