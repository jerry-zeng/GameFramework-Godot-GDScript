class_name ObjectBase
extends RefCounted
## 对象基类。

var name := ""
var target: Variant
var locked := false
var priority := 0
var last_use_time := 0.0


## 初始化对象基类。
func initialize(p_target: Variant, p_name: String = "", p_locked: bool = false, p_priority: int = 0) -> void:
	if p_target == null:
		push_error("Target '%s' is invalid." % p_name)
		return

	name = p_name
	target = p_target
	locked = p_locked
	priority = p_priority
	last_use_time = Time.get_unix_time_from_system()


## 清理对象基类。
func clear() -> void:
	name = ""
	target = null
	locked = false
	priority = 0
	last_use_time = 0.0


## 获取自定义释放检查标记，返回 false 时对象不会被对象池释放。
func get_custom_can_release_flag() -> bool:
	return true


## 获取对象时的事件。
func on_spawn() -> void:
	pass


## 回收对象时的事件。
func on_unspawn() -> void:
	pass


## 释放对象，子类必须重写。
func release(_is_shutdown: bool) -> void:
	pass
