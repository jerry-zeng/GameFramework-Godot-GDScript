class_name WebRequestFailureEventArgs
extends RefCounted
## Web 请求失败事件参数。

var serial_id: int
var web_request_uri: String
var result: int
var error_message: String
var user_data: Variant


func _init(
	p_serial_id: int,
	p_web_request_uri: String,
	p_result: int,
	p_error_message: String,
	p_user_data: Variant
) -> void:
	serial_id = p_serial_id
	web_request_uri = p_web_request_uri
	result = p_result
	error_message = p_error_message
	user_data = p_user_data
