class_name WebRequestCompleteEventArgs
extends GameEventArgs
## Web 请求完成事件参数，成功与失败都会推送。
## 失败时 response_code 为 0、headers 与 body 为空，result 为错误码（超时为 -1）。

const ID := GameEventId.WEB_REQUEST_COMPLETE

var url: String
var result: int
var response_code: int
var headers: PackedStringArray
var body: PackedByteArray


func _init(
	p_url: String = "",
	p_result: int = 0,
	p_response_code: int = 0,
	p_headers: PackedStringArray = PackedStringArray(),
	p_body: PackedByteArray = PackedByteArray()
) -> void:
	url = p_url
	result = p_result
	response_code = p_response_code
	headers = p_headers
	body = p_body


func get_id() -> int:
	return ID
