class_name NetworkMissHeartBeatEventArgs
extends GameEventArgs
## 网络心跳包丢失事件参数。

const ID := GameEventId.NETWORK_MISS_HEART_BEAT

var network_channel: NetworkChannelBase
var miss_count: int


func _init(p_network_channel: NetworkChannelBase, p_miss_count: int) -> void:
	network_channel = p_network_channel
	miss_count = p_miss_count


func get_id() -> int:
	return ID
