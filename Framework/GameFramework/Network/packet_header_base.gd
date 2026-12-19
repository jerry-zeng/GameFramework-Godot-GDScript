class_name PacketHeaderBase
extends RefCounted
## 网络消息包头基类。


## 获取网络消息包长度。
func get_packet_length() -> int:
	push_error("Packet header does not implement 'get_packet_length'.")
	return 0
