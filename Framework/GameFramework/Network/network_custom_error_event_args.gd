class_name NetworkCustomErrorEventArgs
extends GameEventArgs
## 用户自定义网络错误事件参数。

const ID := GameEventId.NETWORK_CUSTOM_ERROR

var network_channel: NetworkChannelBase
var custom_error_data: Variant


func _init(p_network_channel: NetworkChannelBase, p_custom_error_data: Variant) -> void:
	network_channel = p_network_channel
	custom_error_data = p_custom_error_data


func get_id() -> int:
	return ID
