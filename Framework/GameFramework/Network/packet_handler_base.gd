class_name PacketHandlerBase
extends RefCounted
## 网络消息包处理器基类。

## 网络消息包协议编号。
var id: int = 0


## 网络消息包处理函数。
func handle(_sender: Variant, _packet: Packet) -> void:
	push_error("Packet handler does not implement 'handle'.")
