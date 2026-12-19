class_name WebRequestTask
extends TaskBase
## Web 请求任务。

static var _serial := 0

var web_request_uri := ""
var post_data := ""
var timeout := 0.0


static func create(
	p_web_request_uri: String,
	p_post_data: String,
	p_priority: int,
	p_timeout: float,
	p_user_data: Variant
) -> WebRequestTask:
	_serial += 1

	var task := WebRequestTask.new()
	task.initialize_task(_serial, "", p_priority, p_user_data)
	task.web_request_uri = p_web_request_uri
	task.post_data = p_post_data
	task.timeout = p_timeout if p_timeout > 0.0 else 0.0
	task.description = p_web_request_uri
	return task
