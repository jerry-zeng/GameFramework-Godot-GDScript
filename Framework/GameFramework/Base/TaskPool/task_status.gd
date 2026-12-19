class_name TaskStatus
extends RefCounted
## 任务状态。

enum Status {
	## 未开始。
	TODO,
	## 执行中。
	DOING,
	## 完成。
	DONE,
}
