class_name SliceTestDownloadAgentHelper
extends DownloadAgentHelperBase
## 垂直切片验证用的下载代理辅助器，由测试代码手动推送数据与结果。

var last_uri := ""
var last_from_position := -1
var last_to_position := -1
var reset_count := 0


func download(download_uri: String, _user_data: Variant, from_position: int = -1, to_position: int = -1) -> void:
	last_uri = download_uri
	last_from_position = from_position
	last_to_position = to_position


func reset() -> void:
	reset_count += 1


func push(bytes: PackedByteArray) -> void:
	download_agent_helper_update_bytes.emit(bytes, 0, bytes.size())
	download_agent_helper_update_length.emit(bytes.size())


func complete(length: int) -> void:
	download_agent_helper_complete.emit(length)


func fail(delete_downloading: bool, error_message: String) -> void:
	download_agent_helper_error.emit(delete_downloading, error_message)
