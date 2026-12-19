class_name NetworkErrorCode
extends RefCounted
## 网络错误码。

enum Value {
	## 未知错误。
	UNKNOWN = 0,
	## 地址族错误。
	ADDRESS_FAMILY_ERROR,
	## Socket 错误。
	SOCKET_ERROR,
	## 连接错误。
	CONNECT_ERROR,
	## 发送错误。
	SEND_ERROR,
	## 接收错误。
	RECEIVE_ERROR,
	## 序列化错误。
	SERIALIZE_ERROR,
	## 反序列化消息包头错误。
	DESERIALIZE_PACKET_HEADER_ERROR,
	## 反序列化消息包错误。
	DESERIALIZE_PACKET_ERROR,
}
