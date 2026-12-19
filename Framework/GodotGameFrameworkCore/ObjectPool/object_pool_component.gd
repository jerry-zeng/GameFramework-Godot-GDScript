class_name ObjectPoolComponent
extends GameFrameworkComponent
## 对象池组件。

var _object_pool_manager: ObjectPoolManager


var count: int:
	get:
		return _object_pool_manager.count


func on_init() -> void:
	super.on_init()
	_object_pool_manager = GameFrameworkEntry.get_module(ObjectPoolManager) as ObjectPoolManager
	if _object_pool_manager == null:
		GFLog.fatal("Object pool manager is invalid.")


func has_object_pool(object_class: GDScript, object_name: String = "") -> bool:
	return _object_pool_manager.has_object_pool(object_class, object_name)


func get_object_pool(object_class: GDScript, object_name: String = "") -> ObjectPool:
	return _object_pool_manager.get_object_pool(object_class, object_name)


func get_object_pools(condition: Callable) -> Array[ObjectPool]:
	return _object_pool_manager.get_object_pools(condition)


func get_all_object_pools(sort_by_priority: bool = false) -> Array[ObjectPool]:
	return _object_pool_manager.get_all_object_pools(sort_by_priority)


func create_object_pool(
	object_class: GDScript,
	object_name: String = "",
	allow_multi_spawn: bool = false,
	auto_release_interval: float = INF,
	capacity: int = ObjectPool.DEFAULT_CAPACITY,
	expire_time: float = INF,
	priority: int = 0
) -> ObjectPool:
	return _object_pool_manager.create_object_pool(object_class, object_name, allow_multi_spawn, auto_release_interval, capacity, expire_time, priority)


func destroy_object_pool(object_class: GDScript, object_name: String = "") -> bool:
	return _object_pool_manager.destroy_object_pool(object_class, object_name)


func destroy_object_pool_instance(object_pool: ObjectPool) -> bool:
	return _object_pool_manager.destroy_object_pool_instance(object_pool)


func release() -> void:
	_object_pool_manager.release()


func release_all_unused() -> void:
	_object_pool_manager.release_all_unused()
