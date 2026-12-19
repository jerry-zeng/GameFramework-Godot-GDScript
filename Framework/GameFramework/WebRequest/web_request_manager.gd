class_name WebRequestManager
extends GameFrameworkModule
## Web 请求管理器。

signal web_request_success(e: WebRequestSuccessEventArgs)
signal web_request_failure(e: WebRequestFailureEventArgs)

var _task_pool: TaskPool


func _init() -> void:
	_task_pool = TaskPool.new()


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


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	_task_pool.update(elapse_seconds, real_elapse_seconds)


func shutdown() -> void:
	_task_pool.shutdown()


## 增加 Web 请求代理辅助器。
func add_web_request_agent_helper(web_request_agent_helper: WebRequestAgentHelperBase) -> void:
	if web_request_agent_helper == null:
		push_error("Web request agent helper is invalid.")
		return

	var agent := WebRequestAgent.new(web_request_agent_helper)
	agent.on_success = _on_agent_success
	agent.on_failure = _on_agent_failure
	_task_pool.add_agent(agent)


## 根据序列编号获取 Web 请求任务的信息。
func get_web_request_info(serial_id: int) -> TaskInfo:
	return _task_pool.get_task_info(serial_id)


## 增加 Web 请求任务，返回序列编号，失败时返回 0。
## post_data 为空字符串表示 GET；timeout 为 0 或负数表示不超时。
func add_web_request(
	web_request_uri: String,
	post_data: String = "",
	timeout: float = 0.0,
	priority: int = TaskBase.DEFAULT_PRIORITY,
	user_data: Variant = null
) -> int:
	if web_request_uri.is_empty():
		push_error("Web request uri is invalid.")
		return 0

	if total_agent_count <= 0:
		push_error("You must add web request agent first.")
		return 0

	var web_request_task := WebRequestTask.create(web_request_uri, post_data, priority, timeout, user_data)
	_task_pool.add_task(web_request_task)
	return web_request_task.serial_id


## 根据序列编号移除 Web 请求任务。
func remove_web_request(serial_id: int) -> bool:
	return _task_pool.remove_task(serial_id)


## 移除所有 Web 请求任务。
func remove_all_web_requests() -> int:
	return _task_pool.remove_all_tasks()


func _on_agent_success(agent: WebRequestAgent, result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	var task := agent.task as WebRequestTask
	web_request_success.emit(WebRequestSuccessEventArgs.new(task.serial_id, task.web_request_uri, result, response_code, headers, body, task.user_data))


func _on_agent_failure(agent: WebRequestAgent, result: int, error_message: String) -> void:
	var task := agent.task as WebRequestTask
	web_request_failure.emit(WebRequestFailureEventArgs.new(task.serial_id, task.web_request_uri, result, error_message, task.user_data))
