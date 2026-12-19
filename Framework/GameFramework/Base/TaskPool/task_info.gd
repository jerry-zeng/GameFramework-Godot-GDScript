class_name TaskInfo
extends RefCounted
## 任务信息。

var serial_id: int
var tag: String
var priority: int
var user_data: Variant
var status: TaskStatus.Status
var description: String


func _init(
	p_serial_id: int = 0,
	p_tag: String = "",
	p_priority: int = 0,
	p_user_data: Variant = null,
	p_status: TaskStatus.Status = TaskStatus.Status.TODO,
	p_description: String = ""
) -> void:
	serial_id = p_serial_id
	tag = p_tag
	priority = p_priority
	user_data = p_user_data
	status = p_status
	description = p_description
