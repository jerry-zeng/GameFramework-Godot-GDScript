class_name DownloadSuccessEventArgs
extends GameEventArgs
## 下载成功事件参数。

const ID := GameEventId.DOWNLOAD_SUCCESS

var serial_id: int
var download_path: String
var download_uri: String
var current_length: int
var user_data: Variant


func _init(
	p_serial_id: int,
	p_download_path: String,
	p_download_uri: String,
	p_current_length: int,
	p_user_data: Variant
) -> void:
	serial_id = p_serial_id
	download_path = p_download_path
	download_uri = p_download_uri
	current_length = p_current_length
	user_data = p_user_data


func get_id() -> int:
	return ID
