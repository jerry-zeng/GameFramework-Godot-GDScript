class_name NetworkChannelHelperBase
extends RefCounted
## 网络频道辅助器基类，负责消息包的序列化与反序列化。
##
## C# 版通过 out 参数返回用户自定义错误数据，GDScript 没有 out 参数，
## 因此反序列化方法改为返回 [结果, 用户自定义错误数据] 数组。

## 消息包头长度。
var packet_header_length: int = 0


## 初始化网络频道辅助器。
func initialize(_network_channel: NetworkChannelBase) -> void:
	pass


## 关闭并清理网络频道辅助器。
func shutdown() -> void:
	pass


## 准备进行连接。
func prepare_for_connecting() -> void:
	pass


## 发送心跳消息包，返回是否发送成功。
func send_heart_beat() -> bool:
	push_error("Network channel helper does not implement 'send_heart_beat'.")
	return false


## 序列化消息包到目标流，返回是否序列化成功。
func serialize(_packet: Packet, _destination: StreamPeerBuffer) -> bool:
	push_error("Network channel helper does not implement 'serialize'.")
	return false


## 反序列化消息包头，返回 [消息包头, 用户自定义错误数据]。
func deserialize_packet_header(_source: StreamPeerBuffer) -> Array:
	push_error("Network channel helper does not implement 'deserialize_packet_header'.")
	return [null, null]


## 反序列化消息包，返回 [消息包, 用户自定义错误数据]。
func deserialize_packet(_packet_header: PacketHeaderBase, _source: StreamPeerBuffer) -> Array:
	push_error("Network channel helper does not implement 'deserialize_packet'.")
	return [null, null]
