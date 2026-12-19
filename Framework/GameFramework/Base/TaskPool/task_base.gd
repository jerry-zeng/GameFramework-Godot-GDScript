class_name TaskBase
extends RefCounted
## 任务基类。

const DEFAULT_PRIORITY := 0

var serial_id: int = 0
var tag: String = ""
var priority: int = DEFAULT_PRIORITY
var user_data: Variant
var done: bool = false
var description: String = ""


func initialize_task(p_serial_id: int, p_tag: String, p_priority: int, p_user_data: Variant) -> void:
	serial_id = p_serial_id
	tag = p_tag
	priority = p_priority
	user_data = p_user_data
	done = false


func clear() -> void:
	serial_id = 0
	tag = ""
	priority = DEFAULT_PRIORITY
	user_data = null
	done = false
