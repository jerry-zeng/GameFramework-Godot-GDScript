class_name EntityStatus
extends RefCounted
## 实体状态。

enum Status {
	## 未知状态。
	UNKNOWN = 0,
	## 即将初始化。
	WILL_INIT,
	## 已初始化。
	INITED,
	## 即将显示。
	WILL_SHOW,
	## 已显示。
	SHOWED,
	## 即将隐藏。
	WILL_HIDE,
	## 已隐藏。
	HIDDEN,
	## 即将回收。
	WILL_RECYCLE,
	## 已回收。
	RECYCLED,
}
