class_name DownloadAgentHelperBase
extends Node
## 下载代理辅助器基类。

signal download_agent_helper_update_bytes(bytes: PackedByteArray, offset: int, length: int)
signal download_agent_helper_update_length(delta_length: int)
signal download_agent_helper_complete(length: int)
signal download_agent_helper_error(delete_downloading: bool, error_message: String)


## 通过下载代理辅助器发起下载，from_position 与 to_position 为负数表示不限制。
func download(_download_uri: String, _user_data: Variant, _from_position: int = -1, _to_position: int = -1) -> void:
	push_error("Download agent helper must override download.")


## 重置下载代理辅助器，取消在途下载。
func reset() -> void:
	pass
