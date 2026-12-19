class_name TaskAgent
extends RefCounted
## 任务代理基类。

var task: TaskBase


func initialize() -> void:
	pass


func update(_elapse_seconds: float, _real_elapse_seconds: float) -> void:
	pass


func shutdown() -> void:
	pass


## 开始处理任务，返回 StartTaskStatus.Status。
func start(_task: TaskBase) -> StartTaskStatus.Status:
	return StartTaskStatus.Status.UNKNOWN_ERROR


## 停止正在处理的任务并重置任务代理。
func reset() -> void:
	pass
