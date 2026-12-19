class_name NetworkSendState
extends RefCounted
## 发送状态，持有待发送的序列化缓冲区。
##
## C# 版用 MemoryStream 并预留 64K 容量，StreamPeerBuffer 会按需自动扩容，无需预留。

var stream: StreamPeerBuffer = StreamPeerBuffer.new()


func reset() -> void:
	stream.resize(0)
	stream.seek(0)
