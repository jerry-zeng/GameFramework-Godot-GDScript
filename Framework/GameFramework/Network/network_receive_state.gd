class_name NetworkReceiveState
extends RefCounted
## 接收状态，持有当前消息包头或消息包的接收缓冲区。

var stream: StreamPeerBuffer = StreamPeerBuffer.new()
var packet_header: PacketHeaderBase


## 准备接收消息包头。
func prepare_for_packet_header(packet_header_length: int) -> void:
	_reset(packet_header_length, null)


## 准备接收消息包体。
func prepare_for_packet(p_packet_header: PacketHeaderBase) -> void:
	if p_packet_header == null:
		push_error("Packet header is invalid.")
		return

	_reset(p_packet_header.get_packet_length(), p_packet_header)


func _reset(target_length: int, p_packet_header: PacketHeaderBase) -> void:
	if target_length < 0:
		push_error("Target length is invalid.")
		return

	stream.resize(target_length)
	stream.seek(0)
	packet_header = p_packet_header
