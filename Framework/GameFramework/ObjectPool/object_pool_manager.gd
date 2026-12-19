class_name ObjectPoolManager
extends GameFrameworkModule
## 对象池管理器。

## 对象类 -> 名称 -> 对象池。
var _object_pools: Dictionary = {}
var _all_object_pools: Array[ObjectPool] = []


func _init() -> void:
	priority = 6


var count: int:
	get:
		return _all_object_pools.size()


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	for object_pool in _all_object_pools:
		object_pool.update(elapse_seconds, real_elapse_seconds)


func shutdown() -> void:
	for object_pool in _all_object_pools:
		object_pool.shutdown()

	_object_pools.clear()
	_all_object_pools.clear()


## 检查是否存在对象池。
func has_object_pool(object_class: GDScript, object_name: String = "") -> bool:
	var by_name: Dictionary = _object_pools.get(object_class, {})
	return by_name.has(object_name)


## 获取对象池。
func get_object_pool(object_class: GDScript, object_name: String = "") -> ObjectPool:
	var by_name: Dictionary = _object_pools.get(object_class, {})
	return by_name.get(object_name) as ObjectPool


## 获取满足条件的对象池。
func get_object_pools(condition: Callable) -> Array[ObjectPool]:
	var results: Array[ObjectPool] = []
	for object_pool in _all_object_pools:
		if condition.call(object_pool):
			results.append(object_pool)

	return results


## 获取所有对象池。
func get_all_object_pools(sort_by_priority: bool = false) -> Array[ObjectPool]:
	var results: Array[ObjectPool] = _all_object_pools.duplicate()
	if sort_by_priority:
		results.sort_custom(func(a: ObjectPool, b: ObjectPool) -> bool: return a.priority < b.priority)

	return results


## 创建对象池。
func create_object_pool(
	object_class: GDScript,
	object_name: String = "",
	allow_multi_spawn: bool = false,
	auto_release_interval: float = INF,
	capacity: int = ObjectPool.DEFAULT_CAPACITY,
	expire_time: float = INF,
	priority: int = 0
) -> ObjectPool:
	if object_class == null:
		push_error("Object type is invalid.")
		return null

	if has_object_pool(object_class, object_name):
		push_error("Already exist object pool '%s.%s'." % [GFScript.get_class_name(object_class), object_name])
		return null

	var object_pool := ObjectPool.new(object_name, object_class, allow_multi_spawn, auto_release_interval, capacity, expire_time, priority)

	if not _object_pools.has(object_class):
		_object_pools[object_class] = {}
	_object_pools[object_class][object_name] = object_pool
	_all_object_pools.append(object_pool)

	return object_pool


## 销毁对象池。
func destroy_object_pool(object_class: GDScript, object_name: String = "") -> bool:
	if not has_object_pool(object_class, object_name):
		return false

	var object_pool := get_object_pool(object_class, object_name)
	object_pool.shutdown()

	_object_pools[object_class].erase(object_name)
	if (_object_pools[object_class] as Dictionary).is_empty():
		_object_pools.erase(object_class)
	_all_object_pools.erase(object_pool)

	return true


## 销毁对象池。
func destroy_object_pool_instance(object_pool: ObjectPool) -> bool:
	if object_pool == null or not _all_object_pools.has(object_pool):
		return false

	return destroy_object_pool(object_pool.object_class, object_pool.name)


## 释放对象池中的可释放对象。
func release() -> void:
	for object_pool in _all_object_pools:
		object_pool.release()


## 释放对象池中的所有未使用对象。
func release_all_unused() -> void:
	for object_pool in get_all_object_pools(true):
		object_pool.release_all_unused()
