class_name WebRequestAgent
extends TaskAgent
## Web 请求代理。

var helper: WebRequestAgentHelperBase
## 签名：func(agent: WebRequestAgent, result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray)
var on_success: Callable
## 签名：func(agent: WebRequestAgent, result: int, error_message: String)
var on_failure: Callable

var _wait_time := 0.0


func _init(p_helper: WebRequestAgentHelperBase) -> void:
	helper = p_helper


func initialize() -> void:
	helper.web_request_agent_helper_complete.connect(_on_helper_complete)
	helper.web_request_agent_helper_error.connect(_on_helper_error)


## 轮询代理，负责超时检测。
func update(_elapse_seconds: float, real_elapse_seconds: float) -> void:
	if task == null or task.done:
		return

	var web_request_task := task as WebRequestTask
	if web_request_task.timeout <= 0.0:
		return

	_wait_time += real_elapse_seconds
	if _wait_time >= web_request_task.timeout:
		# 超时：取消底层请求并上报失败，result 约定为 -1。
		helper.reset()
		if on_failure.is_valid():
			on_failure.call(self, -1, "Web request timeout.")
		task.done = true


func shutdown() -> void:
	reset()
	helper.web_request_agent_helper_complete.disconnect(_on_helper_complete)
	helper.web_request_agent_helper_error.disconnect(_on_helper_error)


func start(p_task: TaskBase) -> StartTaskStatus.Status:
	task = p_task
	_wait_time = 0.0

	var web_request_task := task as WebRequestTask
	helper.request(web_request_task.web_request_uri, web_request_task.post_data, web_request_task.user_data)
	return StartTaskStatus.Status.CAN_RESUME


func reset() -> void:
	helper.reset()
	task = null
	_wait_time = 0.0


func _on_helper_complete(_uri: String, result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if task == null or task.done:
		return

	if on_success.is_valid():
		on_success.call(self, result, response_code, headers, body)

	task.done = true


func _on_helper_error(_uri: String, result: int, error_message: String) -> void:
	if task == null or task.done:
		return

	if on_failure.is_valid():
		on_failure.call(self, result, error_message)

	task.done = true
