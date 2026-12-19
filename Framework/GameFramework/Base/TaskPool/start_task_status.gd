class_name StartTaskStatus
extends RefCounted
## 开始处理任务的状态。

enum Status {
	## 可以立刻处理完成此任务。
	DONE,
	## 可以继续处理此任务。
	CAN_RESUME,
	## 不能继续处理此任务，需等待其它任务执行完成。
	HAS_TO_WAIT,
	## 不能继续处理此任务，出现未知错误。
	UNKNOWN_ERROR,
}
