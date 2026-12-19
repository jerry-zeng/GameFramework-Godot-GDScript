class_name WebRequestSuccessEventArgs
extends RefCounted
## Web 请求成功事件参数。

var serial_id: int
var web_request_uri: String
var result: int
var response_code: int
var headers: PackedStringArray
var body: PackedByteArray
var user_data: Variant


func _init(
	p_serial_id: int,
	p_web_request_uri: String,
	p_result: int,
	p_response_code: int,
	p_headers: PackedStringArray,
	p_body: PackedByteArray,
	p_user_data: Variant
) -> void:
	serial_id = p_serial_id
	web_request_uri = p_web_request_uri
	result = p_result
	response_code = p_response_code
	headers = p_headers
	body = p_body
	user_data = p_user_data
