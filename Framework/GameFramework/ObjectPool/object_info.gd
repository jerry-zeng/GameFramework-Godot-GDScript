class_name ObjectInfo
extends RefCounted
## 对象信息。

var name: String
var locked: bool
var custom_can_release_flag: bool
var priority: int
var last_use_time: float
var spawn_count: int


func _init(
	p_name: String,
	p_locked: bool,
	p_custom_can_release_flag: bool,
	p_priority: int,
	p_last_use_time: float,
	p_spawn_count: int
) -> void:
	name = p_name
	locked = p_locked
	custom_can_release_flag = p_custom_can_release_flag
	priority = p_priority
	last_use_time = p_last_use_time
	spawn_count = p_spawn_count


var is_in_use: bool:
	get:
		return spawn_count > 0
