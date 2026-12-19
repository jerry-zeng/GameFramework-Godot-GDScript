class_name PooledObject
extends RefCounted
## 对象池内部对象，记录对象的获取计数。

var obj: ObjectBase
var spawn_count := 0


func _init(p_obj: ObjectBase, spawned: bool) -> void:
	obj = p_obj
	spawn_count = 1 if spawned else 0
	if spawned:
		obj.on_spawn()


var is_in_use: bool:
	get:
		return spawn_count > 0


## 查看对象。
func peek() -> ObjectBase:
	return obj


## 获取对象。
func spawn() -> ObjectBase:
	spawn_count += 1
	obj.last_use_time = Time.get_unix_time_from_system()
	obj.on_spawn()
	return obj


## 回收对象。
func unspawn() -> void:
	obj.on_unspawn()
	obj.last_use_time = Time.get_unix_time_from_system()
	spawn_count -= 1
	if spawn_count < 0:
		push_error("Object '%s' spawn count is less than 0." % obj.name)
		spawn_count = 0


## 释放对象。
func release(is_shutdown: bool) -> void:
	obj.release(is_shutdown)
	obj.clear()
	obj = null
	spawn_count = 0
