class_name NetworkErrorEventArgs
extends GameEventArgs
## 网络错误事件参数。
##
## socket_error_code 为 Godot 的 Error 错误码，对应 C# 版的 SocketError。

const ID := GameEventId.NETWORK_ERROR

var network_channel: NetworkChannelBase
var error_code: int
var socket_error_code: int
var error_message: String


func _init(p_network_channel: NetworkChannelBase, p_error_code: int, p_socket_error_code: int, p_error_message: String) -> void:
	network_channel = p_network_channel
	error_code = p_error_code
	socket_error_code = p_socket_error_code
	error_message = p_error_message


func get_id() -> int:
	return ID
