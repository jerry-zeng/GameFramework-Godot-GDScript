class_name DownloadFailureEventArgs
extends GameEventArgs
## 下载失败事件参数。

const ID := GameEventId.DOWNLOAD_FAILURE

var serial_id: int
var download_path: String
var download_uri: String
var error_message: String
var user_data: Variant


func _init(
	p_serial_id: int,
	p_download_path: String,
	p_download_uri: String,
	p_error_message: String,
	p_user_data: Variant
) -> void:
	serial_id = p_serial_id
	download_path = p_download_path
	download_uri = p_download_uri
	error_message = p_error_message
	user_data = p_user_data


func get_id() -> int:
	return ID
