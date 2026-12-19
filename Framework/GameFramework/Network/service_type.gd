class_name ServiceType
extends RefCounted
## 网络服务类型。

enum Value {
	## TCP 网络服务。
	TCP = 0,
	## 使用同步接收的 TCP 网络服务。
	TCP_WITH_SYNC_RECEIVE,
}
