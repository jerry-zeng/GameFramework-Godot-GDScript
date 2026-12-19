class_name ObjectPool
extends RefCounted
## 对象池。

const DEFAULT_CAPACITY := 2147483647

var name := ""
var object_class: GDScript
var allow_multi_spawn := false
var auto_release_interval := INF
var priority := 0

var _capacity := DEFAULT_CAPACITY
var _expire_time := INF
var _auto_release_time := 0.0
## 名称 -> Array[PooledObject]，保持注册顺序。
var _objects: Dictionary = {}
## 目标对象 -> PooledObject。
var _object_map: Dictionary = {}
var _cached_can_release: Array[ObjectBase] = []
var _cached_to_release: Array[ObjectBase] = []


func _init(
	p_name: String,
	p_object_class: GDScript,
	p_allow_multi_spawn: bool,
	p_auto_release_interval: float,
	p_capacity: int,
	p_expire_time: float,
	p_priority: int
) -> void:
	name = p_name
	object_class = p_object_class
	allow_multi_spawn = p_allow_multi_spawn
	auto_release_interval = p_auto_release_interval
	_capacity = p_capacity
	_expire_time = p_expire_time
	priority = p_priority


var count: int:
	get:
		return _object_map.size()


var can_release_count: int:
	get:
		_get_can_release_objects(_cached_can_release)
		return _cached_can_release.size()


var full_name: String:
	get:
		var type_name := GFScript.get_class_name(object_class)
		return type_name if name.is_empty() else "%s.%s" % [type_name, name]


var capacity: int:
	get:
		return _capacity
	set(value):
		if value < 0:
			push_error("Capacity is invalid.")
			return

		if _capacity == value:
			return

		_capacity = value
		release()


var expire_time: float:
	get:
		return _expire_time
	set(value):
		if value < 0.0:
			push_error("ExpireTime is invalid.")
			return

		if _expire_time == value:
			return

		_expire_time = value
		release()


## 注册对象。
func register(obj: ObjectBase, spawned: bool) -> void:
	if obj == null:
		push_error("Object is invalid.")
		return

	if _object_map.has(obj.target):
		push_error("Target is already exist in object pool '%s'." % full_name)
		return

	var pooled := PooledObject.new(obj, spawned)
	if not _objects.has(obj.name):
		var list: Array[PooledObject] = []
		_objects[obj.name] = list
	_objects[obj.name].append(pooled)
	_object_map[obj.target] = pooled

	if count > _capacity:
		release()


## 检查是否存在可获取的对象。
func can_spawn(object_name: String = "") -> bool:
	if not _objects.has(object_name):
		return false

	for pooled: PooledObject in _objects[object_name]:
		if allow_multi_spawn or not pooled.is_in_use:
			return true

	return false


## 获取对象。
func spawn(object_name: String = "") -> ObjectBase:
	if not _objects.has(object_name):
		return null

	for pooled: PooledObject in _objects[object_name]:
		if allow_multi_spawn or not pooled.is_in_use:
			return pooled.spawn()

	return null


## 回收对象。
func unspawn(obj: ObjectBase) -> void:
	if obj == null:
		push_error("Object is invalid.")
		return

	unspawn_target(obj.target)


## 回收目标对象。
func unspawn_target(target: Variant) -> void:
	var pooled := _get_pooled(target)
	if pooled == null:
		push_error("Can not find target in object pool '%s'." % full_name)
		return

	pooled.unspawn()
	if count > _capacity and pooled.spawn_count <= 0:
		release()


## 回收全部正在使用的对象。
func unspawn_all() -> void:
	var targets := _object_map.keys()
	for i in range(targets.size() - 1, -1, -1):
		if not _object_map.has(targets[i]):
			continue

		var pooled: PooledObject = _object_map[targets[i]]
		# 允许多次获取的对象可能被获取了多次，需要逐次回收。
		while pooled.is_in_use:
			pooled.unspawn()
			if count > _capacity and pooled.spawn_count <= 0:
				release()


## 设置对象是否被加锁。
func set_locked(obj: ObjectBase, locked: bool) -> void:
	if obj == null:
		push_error("Object is invalid.")
		return

	set_locked_target(obj.target, locked)


## 设置目标对象是否被加锁。
func set_locked_target(target: Variant, locked: bool) -> void:
	var pooled := _get_pooled(target)
	if pooled == null:
		push_error("Can not find target in object pool '%s'." % full_name)
		return

	pooled.obj.locked = locked


## 设置对象的优先级。
func set_priority(obj: ObjectBase, priority: int) -> void:
	if obj == null:
		push_error("Object is invalid.")
		return

	set_priority_target(obj.target, priority)


## 设置目标对象的优先级。
func set_priority_target(target: Variant, priority: int) -> void:
	var pooled := _get_pooled(target)
	if pooled == null:
		push_error("Can not find target in object pool '%s'." % full_name)
		return

	pooled.obj.priority = priority


## 释放对象。
func release_object(obj: ObjectBase) -> bool:
	if obj == null:
		push_error("Object is invalid.")
		return false

	return release_object_by_target(obj.target)


## 释放目标对象。
func release_object_by_target(target: Variant) -> bool:
	var pooled := _get_pooled(target)
	if pooled == null:
		return false

	if pooled.is_in_use or pooled.obj.locked or not pooled.obj.get_custom_can_release_flag():
		return false

	var object_name := pooled.obj.name
	var list: Array[PooledObject] = _objects[object_name]
	list.erase(pooled)
	if list.is_empty():
		_objects.erase(object_name)
	_object_map.erase(target)

	pooled.release(false)
	return true


## 释放对象池中的可释放对象，超出容量的部分会被释放。
func release() -> void:
	release_with_filter(count - _capacity)


## 释放对象池中的可释放对象。
## filter 签名：func(candidates: Array[ObjectBase], to_release_count: int, expire_time: float) -> Array[ObjectBase]，
## 传入空 Callable 时使用默认筛选：先释放已过期对象，再按优先级和上次使用时间升序释放。
func release_with_filter(to_release_count: int, filter: Callable = Callable()) -> void:
	var release_filter := filter if filter.is_valid() else _default_release_filter

	to_release_count = maxi(to_release_count, 0)

	var expire := -INF
	if _expire_time < INF:
		expire = Time.get_unix_time_from_system() - _expire_time

	_auto_release_time = 0.0
	_get_can_release_objects(_cached_can_release)

	var to_release_objects: Variant = release_filter.call(_cached_can_release, to_release_count, expire)
	if to_release_objects == null:
		return

	var release_list: Array = to_release_objects
	if release_list.is_empty():
		return

	for to_release_object: ObjectBase in release_list:
		release_object(to_release_object)


## 释放对象池中的所有未使用对象。
func release_all_unused() -> void:
	_auto_release_time = 0.0
	_get_can_release_objects(_cached_can_release)
	for to_release_object in _cached_can_release:
		release_object(to_release_object)


## 获取所有对象信息。
func get_all_object_infos() -> Array[ObjectInfo]:
	var results: Array[ObjectInfo] = []
	for list: Array[PooledObject] in _objects.values():
		for pooled in list:
			var obj := pooled.obj
			results.append(ObjectInfo.new(obj.name, obj.locked, obj.get_custom_can_release_flag(), obj.priority, obj.last_use_time, pooled.spawn_count))

	return results


func update(_elapse_seconds: float, real_elapse_seconds: float) -> void:
	if auto_release_interval < INF:
		# 封顶避免长运行会话中累加精度丢失。
		_auto_release_time += real_elapse_seconds
		if _auto_release_time > auto_release_interval:
			_auto_release_time = auto_release_interval

	if _auto_release_time >= auto_release_interval:
		release()


func shutdown() -> void:
	for pooled: PooledObject in _object_map.values():
		pooled.release(true)

	_objects.clear()
	_object_map.clear()
	_cached_can_release.clear()
	_cached_to_release.clear()


func _get_pooled(target: Variant) -> PooledObject:
	if target == null:
		push_error("Target is invalid.")
		return null

	return _object_map.get(target) as PooledObject


func _get_can_release_objects(results: Array[ObjectBase]) -> void:
	results.clear()
	for pooled: PooledObject in _object_map.values():
		if pooled.is_in_use or pooled.obj.locked or not pooled.obj.get_custom_can_release_flag():
			continue

		results.append(pooled.obj)


func _default_release_filter(candidates: Array[ObjectBase], to_release_count: int, expire: float) -> Array[ObjectBase]:
	_cached_to_release.clear()

	if expire > -INF:
		var i := candidates.size() - 1
		while i >= 0:
			if candidates[i].last_use_time <= expire:
				_cached_to_release.append(candidates[i])
				candidates.remove_at(i)
			i -= 1

		to_release_count -= _cached_to_release.size()

	if to_release_count > 0 and not candidates.is_empty():
		candidates.sort_custom(func(a: ObjectBase, b: ObjectBase) -> bool:
			if a.priority != b.priority:
				return a.priority < b.priority
			return a.last_use_time < b.last_use_time)

		for j in mini(to_release_count, candidates.size()):
			_cached_to_release.append(candidates[j])

	return _cached_to_release
