class_name HasAssetResult
extends RefCounted
## 检查资源是否存在的结果。

enum Result {
	## 资源不存在。
	NOT_EXIST = 0,
	## 资源尚未准备完毕。
	NOT_READY,
	## 存在资源且存储在磁盘上。
	ASSET_ON_DISK,
	## 存在资源且存储在文件系统里。
	ASSET_ON_FILE_SYSTEM,
	## 存在二进制资源且存储在磁盘上。
	BINARY_ON_DISK,
}
