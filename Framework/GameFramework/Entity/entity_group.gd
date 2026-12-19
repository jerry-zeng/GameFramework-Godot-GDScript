class_name EntityGroup
extends RefCounted
## 实体组，管理组内实体与实体实例对象池。

var name := ""
## 实体组辅助器，实体实例挂载在该节点下。
var helper: EntityGroupHelperBase

var _instance_pool: ObjectPool
var _entities: Array = []


func _init(
	p_name: String,
	instance_auto_release_interval: float,
	instance_capacity: int,
	instance_expire_time: float,
	instance_priority: int,
	entity_group_helper: EntityGroupHelperBase,
	object_pool_manager: ObjectPoolManager
) -> void:
	if p_name.is_empty():
		push_error("Entity group name is invalid.")
		return

	if entity_group_helper == null:
		push_error("Entity group helper is invalid.")
		return

	name = p_name
	helper = entity_group_helper
	_instance_pool = object_pool_manager.create_object_pool(
		EntityInstanceObject,
		"Entity Instance Pool (%s)" % p_name,
		false,
		instance_auto_release_interval,
		instance_capacity,
		instance_expire_time,
		instance_priority
	)


var entity_count: int:
	get:
		return _entities.size()


var instance_auto_release_interval: float:
	get:
		return _instance_pool.auto_release_interval
	set(value):
		_instance_pool.auto_release_interval = value


var instance_capacity: int:
	get:
		return _instance_pool.capacity
	set(value):
		_instance_pool.capacity = value


var instance_expire_time: float:
	get:
		return _instance_pool.expire_time
	set(value):
		_instance_pool.expire_time = value


var instance_priority: int:
	get:
		return _instance_pool.priority
	set(value):
		_instance_pool.priority = value


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	# 实体可能在轮询期间隐藏自己或随组件退树被释放，快照加检查避免更新已移除的实体。
	for entity: Variant in _entities.duplicate():
		if _entities.has(entity) and is_instance_valid(entity):
			entity.on_update(elapse_seconds, real_elapse_seconds)


func has_entity(entity_id: int) -> bool:
	for entity: Variant in _entities:
		if entity.id == entity_id:
			return true

	return false


func has_entity_asset(entity_asset_name: String) -> bool:
	if entity_asset_name.is_empty():
		push_error("Entity asset name is invalid.")
		return false

	for entity: Variant in _entities:
		if entity.entity_asset_name == entity_asset_name:
			return true

	return false


func get_entity(entity_id: int) -> Variant:
	for entity: Variant in _entities:
		if entity.id == entity_id:
			return entity

	return null


func get_entity_by_asset_name(entity_asset_name: String) -> Variant:
	if entity_asset_name.is_empty():
		push_error("Entity asset name is invalid.")
		return null

	for entity: Variant in _entities:
		if entity.entity_asset_name == entity_asset_name:
			return entity

	return null


func get_entities(entity_asset_name: String) -> Array:
	if entity_asset_name.is_empty():
		push_error("Entity asset name is invalid.")
		return []

	var results: Array = []
	for entity: Variant in _entities:
		if entity.entity_asset_name == entity_asset_name:
			results.append(entity)

	return results


func get_all_entities() -> Array:
	return _entities.duplicate()


func add_entity(entity: Variant) -> void:
	_entities.append(entity)


func remove_entity(entity: Variant) -> void:
	if not _entities.has(entity):
		push_error("Entity group '%s' not exists specified entity '[%d]%s'." % [name, entity.id, entity.entity_asset_name])
		return

	_entities.erase(entity)


func register_entity_instance_object(obj: EntityInstanceObject, spawned: bool) -> void:
	_instance_pool.register(obj, spawned)


func spawn_entity_instance_object(entity_asset_name: String) -> EntityInstanceObject:
	return _instance_pool.spawn(entity_asset_name) as EntityInstanceObject


func unspawn_entity(entity: Variant) -> void:
	_instance_pool.unspawn_target(entity.handle)


func set_entity_instance_locked(entity_instance: Variant, locked: bool) -> void:
	if entity_instance == null:
		push_error("Entity instance is invalid.")
		return

	_instance_pool.set_locked_target(entity_instance, locked)


func set_entity_instance_priority(entity_instance: Variant, priority: int) -> void:
	if entity_instance == null:
		push_error("Entity instance is invalid.")
		return

	_instance_pool.set_priority_target(entity_instance, priority)
