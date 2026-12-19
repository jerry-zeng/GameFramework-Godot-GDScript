class_name WebRequestAgentHelperBase
extends Node
## Web 请求代理辅助器基类。

signal web_request_agent_helper_complete(uri: String, result: int, response_code: int, headers: PackedStringArray, body: PackedByteArray)
signal web_request_agent_helper_error(uri: String, result: int, error_message: String)


## 通过 Web 请求代理辅助器发起 Web 请求，post_data 为空字符串表示 GET。
func request(_web_request_uri: String, _post_data: String, _user_data: Variant) -> void:
	push_error("Web request agent helper must override request.")


## 重置 Web 请求代理辅助器，取消在途请求。
func reset() -> void:
	pass
