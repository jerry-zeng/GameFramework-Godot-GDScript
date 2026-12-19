class_name DefaultWebRequestAgentHelper
extends WebRequestAgentHelperBase
## 默认 Web 请求代理辅助器，内部持有一个 HTTPRequest 节点。
## 每个实例可复用于顺序请求；reset 取消在途请求并抑制迟到的完成信号。

var _http_request: HTTPRequest
var _cancelled := false
var _current_uri := ""


func _init() -> void:
	_http_request = HTTPRequest.new()
	add_child(_http_request)
	_http_request.request_completed.connect(_on_request_completed)


func request(web_request_uri: String, post_data: String, _user_data: Variant) -> void:
	_cancelled = false
	_current_uri = web_request_uri

	var err := Error.OK
	if post_data.is_empty():
		err = _http_request.request(web_request_uri)
	else:
		err = _http_request.request(web_request_uri, PackedStringArray(), HTTPClient.METHOD_POST, post_data)

	if err != Error.OK:
		web_request_agent_helper_error.emit(web_request_uri, err, "Request failed: %s" % error_string(err))


func reset() -> void:
	_cancelled = true
	_http_request.cancel_request()


func _on_request_completed(result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray) -> void:
	if _cancelled:
		return

	web_request_agent_helper_complete.emit(_current_uri, result, response_code, headers, body)
