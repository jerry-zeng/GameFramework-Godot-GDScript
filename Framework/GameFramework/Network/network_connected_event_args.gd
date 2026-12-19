class_name NetworkConnectedEventArgs
extends GameEventArgs
## 网络连接成功事件参数。

const ID := GameEventId.NETWORK_CONNECTED

var network_channel: NetworkChannelBase
var user_data: Variant


func _init(p_network_channel: NetworkChannelBase, p_user_data: Variant) -> void:
	network_channel = p_network_channel
	user_data = p_user_data


func get_id() -> int:
	return ID
