class_name Packet
extends GameEventArgs
## 网络消息包基类。
##
## 子类必须重写 get_id() 返回协议编号，网络频道按该编号分发到已注册的消息包处理器。
