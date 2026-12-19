class_name LoadResourceStatus
extends RefCounted
## 加载资源状态。

enum Status {
	## 加载资源完成。
	SUCCESS = 0,
	## 资源不存在。
	NOT_EXIST,
	## 资源尚未准备完毕。
	NOT_READY,
	## 加载中。
	IN_PROGRESS,
	## 加载资源错误。
	ASSET_ERROR,
}
