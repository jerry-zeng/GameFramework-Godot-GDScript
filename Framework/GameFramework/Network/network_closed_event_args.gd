class_name NetworkClosedEventArgs
extends GameEventArgs
## 网络连接关闭事件参数。

const ID := GameEventId.NETWORK_CLOSED

var network_channel: NetworkChannelBase


func _init(p_network_channel: NetworkChannelBase) -> void:
	network_channel = p_network_channel


func get_id() -> int:
	return ID
