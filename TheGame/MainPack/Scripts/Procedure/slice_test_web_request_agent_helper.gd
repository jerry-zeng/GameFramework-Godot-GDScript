class_name SliceTestWebRequestAgentHelper
extends WebRequestAgentHelperBase
## 切片验证用的 Web 请求代理辅助器，按预设结果立即回调。

var complete_immediately := true
var last_uri := ""
var last_post_data := ""
var reset_count := 0


func request(web_request_uri: String, post_data: String, _user_data: Variant) -> void:
	last_uri = web_request_uri
	last_post_data = post_data

	if complete_immediately:
		web_request_agent_helper_complete.emit(web_request_uri, 0, 200, PackedStringArray(["Content-Type: text/plain"]), PackedByteArray([1, 2, 3]))


func reset() -> void:
	reset_count += 1
