class_name SliceTestTaskAgent
extends TaskAgent
## 切片验证用的任务代理，按预设状态序列返回开始状态。

var start_status: StartTaskStatus.Status = StartTaskStatus.Status.CAN_RESUME
var start_count := 0
var update_count := 0


func start(p_task: TaskBase) -> StartTaskStatus.Status:
	task = p_task
	start_count += 1
	return start_status


func update(_elapse_seconds: float, _real_elapse_seconds: float) -> void:
	update_count += 1


func reset() -> void:
	task = null
