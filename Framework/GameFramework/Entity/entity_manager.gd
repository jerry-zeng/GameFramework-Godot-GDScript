class_name EntityManager
extends GameFrameworkModule
## 实体管理器。

signal show_entity_success(e: ShowEntitySuccessEventArgs)
signal show_entity_failure(e: ShowEntityFailureEventArgs)
signal show_entity_update(e: ShowEntityUpdateEventArgs)
signal hide_entity_complete(e: HideEntityCompleteEventArgs)

const DEFAULT_PRIORITY := 0

## 实体编号 -> EntityInfo。
var _entity_infos: Dictionary = {}
## 实体组名称 -> EntityGroup。
var _entity_groups: Dictionary = {}
## 实体编号 -> 加载序列编号。
var _entities_being_loaded: Dictionary = {}
## 加载完成后需要直接释放的序列编号集合。
var _entities_to_release_on_load: Dictionary = {}
var _recycle_queue: Array[EntityInfo] = []
var _load_asset_callbacks: LoadAssetCallbacks
var _object_pool_manager: ObjectPoolManager
var _resource_manager: ResourceManager
var _entity_helper: EntityHelperBase
var _serial := 0
var _is_shutdown := false


func _init() -> void:
	_load_asset_callbacks = LoadAssetCallbacks.new(_load_asset_success_callback, _load_asset_failure_callback, _load_asset_update_callback)


var entity_count: int:
	get:
		return _entity_infos.size()


var entity_group_count: int:
	get:
		return _entity_groups.size()


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	while not _recycle_queue.is_empty():
		var entity_info: EntityInfo = _recycle_queue.pop_front()
		var entity: Variant = entity_info.entity
		# 实体实例可能随组件退树一并释放，此时直接跳过回收。
		if not is_instance_valid(entity):
			continue

		var entity_group := entity.entity_group as EntityGroup
		if entity_group == null:
			push_error("Entity group is invalid.")
			continue

		entity_info.status = EntityStatus.Status.WILL_RECYCLE
		entity.on_recycle()
		entity_info.status = EntityStatus.Status.RECYCLED
		entity_group.unspawn_entity(entity)

	for entity_group: EntityGroup in _entity_groups.values():
		entity_group.update(elapse_seconds, real_elapse_seconds)


func shutdown() -> void:
	_is_shutdown = true
	hide_all_loaded_entities()
	_entity_groups.clear()
	_entities_being_loaded.clear()
	_entities_to_release_on_load.clear()
	_recycle_queue.clear()


func set_object_pool_manager(object_pool_manager: ObjectPoolManager) -> void:
	if object_pool_manager == null:
		push_error("Object pool manager is invalid.")
		return

	_object_pool_manager = object_pool_manager


func set_resource_manager(resource_manager: ResourceManager) -> void:
	if resource_manager == null:
		push_error("Resource manager is invalid.")
		return

	_resource_manager = resource_manager


func set_entity_helper(entity_helper: EntityHelperBase) -> void:
	if entity_helper == null:
		push_error("Entity helper is invalid.")
		return

	_entity_helper = entity_helper


func has_entity_group(entity_group_name: String) -> bool:
	if entity_group_name.is_empty():
		push_error("Entity group name is invalid.")
		return false

	return _entity_groups.has(entity_group_name)


func get_entity_group(entity_group_name: String) -> EntityGroup:
	if entity_group_name.is_empty():
		push_error("Entity group name is invalid.")
		return null

	return _entity_groups.get(entity_group_name) as EntityGroup


func get_all_entity_groups() -> Array:
	return _entity_groups.values()


func add_entity_group(
	entity_group_name: String,
	instance_auto_release_interval: float,
	instance_capacity: int,
	instance_expire_time: float,
	instance_priority: int,
	entity_group_helper: EntityGroupHelperBase
) -> bool:
	if entity_group_name.is_empty():
		push_error("Entity group name is invalid.")
		return false

	if entity_group_helper == null:
		push_error("Entity group helper is invalid.")
		return false

	if _object_pool_manager == null:
		push_error("You must set object pool manager first.")
		return false

	if has_entity_group(entity_group_name):
		return false

	_entity_groups[entity_group_name] = EntityGroup.new(
		entity_group_name,
		instance_auto_release_interval,
		instance_capacity,
		instance_expire_time,
		instance_priority,
		entity_group_helper,
		_object_pool_manager
	)
	return true


func has_entity(entity_id: int) -> bool:
	return _entity_infos.has(entity_id)


func has_entity_asset(entity_asset_name: String) -> bool:
	if entity_asset_name.is_empty():
		push_error("Entity asset name is invalid.")
		return false

	for entity_info: EntityInfo in _entity_infos.values():
		if entity_info.entity.entity_asset_name == entity_asset_name:
			return true

	return false


func get_entity(entity_id: int) -> Variant:
	var entity_info := _get_entity_info(entity_id)
	return null if entity_info == null else entity_info.entity


func get_entity_by_asset_name(entity_asset_name: String) -> Variant:
	if entity_asset_name.is_empty():
		push_error("Entity asset name is invalid.")
		return null

	for entity_info: EntityInfo in _entity_infos.values():
		if entity_info.entity.entity_asset_name == entity_asset_name:
			return entity_info.entity

	return null


func get_entities(entity_asset_name: String) -> Array:
	if entity_asset_name.is_empty():
		push_error("Entity asset name is invalid.")
		return []

	var results: Array = []
	for entity_info: EntityInfo in _entity_infos.values():
		if entity_info.entity.entity_asset_name == entity_asset_name:
			results.append(entity_info.entity)

	return results


func get_all_loaded_entities() -> Array:
	var results: Array = []
	for entity_info: EntityInfo in _entity_infos.values():
		results.append(entity_info.entity)

	return results


func get_all_loading_entity_ids() -> Array[int]:
	var results: Array[int] = []
	for entity_id: int in _entities_being_loaded.keys():
		results.append(entity_id)

	return results


func is_loading_entity(entity_id: int) -> bool:
	return _entities_being_loaded.has(entity_id)


func is_valid_entity(entity: Variant) -> bool:
	if entity == null:
		return false

	return has_entity(entity.id)


## 显示实体，参数非法或实体状态冲突时返回 false。
func show_entity(
	entity_id: int,
	entity_asset_name: String,
	entity_group_name: String,
	priority: int = DEFAULT_PRIORITY,
	user_data: Variant = null
) -> bool:
	if _resource_manager == null:
		push_error("You must set resource manager first.")
		return false

	if not is_instance_valid(_entity_helper):
		push_error("You must set entity helper first.")
		return false

	if entity_asset_name.is_empty():
		push_error("Entity asset name is invalid.")
		return false

	if entity_group_name.is_empty():
		push_error("Entity group name is invalid.")
		return false

	if has_entity(entity_id):
		push_error("Entity id '%d' is already exist." % entity_id)
		return false

	if is_loading_entity(entity_id):
		push_error("Entity '%d' is already being loaded." % entity_id)
		return false

	var entity_group := get_entity_group(entity_group_name)
	if entity_group == null:
		push_error("Entity group '%s' is not exist." % entity_group_name)
		return false

	var entity_instance_object := entity_group.spawn_entity_instance_object(entity_asset_name)
	if entity_instance_object == null:
		_serial += 1
		_entities_being_loaded[entity_id] = _serial
		_resource_manager.load_asset(
			entity_asset_name,
			priority,
			_load_asset_callbacks,
			ShowEntityInfo.create(_serial, entity_id, entity_group, user_data)
		)
		return true

	_internal_show_entity(entity_id, entity_asset_name, entity_group, entity_instance_object.target, false, 0.0, user_data)
	return true


func hide_entity(entity_id: int, user_data: Variant = null) -> void:
	if is_loading_entity(entity_id):
		_entities_to_release_on_load[_entities_being_loaded[entity_id]] = true
		_entities_being_loaded.erase(entity_id)
		return

	var entity_info := _get_entity_info(entity_id)
	if entity_info == null:
		push_error("Can not find entity '%d'." % entity_id)
		return

	_internal_hide_entity(entity_info, user_data)


func hide_entity_instance(entity: Variant, user_data: Variant = null) -> void:
	if entity == null:
		push_error("Entity is invalid.")
		return

	hide_entity(entity.id, user_data)


func hide_all_loaded_entities(user_data: Variant = null) -> void:
	# 隐藏实体时会连带隐藏子实体，快照加存在性检查避免重复处理。
	for entity_id: int in _entity_infos.keys():
		var entity_info := _get_entity_info(entity_id)
		if entity_info != null:
			_internal_hide_entity(entity_info, user_data)


func hide_all_loading_entities() -> void:
	for serial_id: int in _entities_being_loaded.values():
		_entities_to_release_on_load[serial_id] = true

	_entities_being_loaded.clear()


func get_parent_entity(child_entity_id: int) -> Variant:
	var child_entity_info := _get_entity_info(child_entity_id)
	if child_entity_info == null:
		push_error("Can not find child entity '%d'." % child_entity_id)
		return null

	return child_entity_info.parent_entity


func get_child_entity_count(parent_entity_id: int) -> int:
	var parent_entity_info := _get_entity_info(parent_entity_id)
	if parent_entity_info == null:
		push_error("Can not find parent entity '%d'." % parent_entity_id)
		return 0

	return parent_entity_info.child_entity_count


func get_child_entity(parent_entity_id: int) -> Variant:
	var parent_entity_info := _get_entity_info(parent_entity_id)
	if parent_entity_info == null:
		push_error("Can not find parent entity '%d'." % parent_entity_id)
		return null

	return parent_entity_info.get_child_entity()


func get_child_entities(parent_entity_id: int) -> Array:
	var parent_entity_info := _get_entity_info(parent_entity_id)
	if parent_entity_info == null:
		push_error("Can not find parent entity '%d'." % parent_entity_id)
		return []

	return parent_entity_info.get_child_entities()


func attach_entity(child_entity_id: int, parent_entity_id: int, user_data: Variant = null) -> void:
	if child_entity_id == parent_entity_id:
		push_error("Can not attach entity when child entity id equals to parent entity id '%d'." % parent_entity_id)
		return

	var child_entity_info := _get_entity_info(child_entity_id)
	if child_entity_info == null:
		push_error("Can not find child entity '%d'." % child_entity_id)
		return

	if child_entity_info.status >= EntityStatus.Status.WILL_HIDE:
		push_error("Can not attach entity when child entity status is '%s'." % EntityStatus.Status.keys()[child_entity_info.status])
		return

	var parent_entity_info := _get_entity_info(parent_entity_id)
	if parent_entity_info == null:
		push_error("Can not find parent entity '%d'." % parent_entity_id)
		return

	if parent_entity_info.status >= EntityStatus.Status.WILL_HIDE:
		push_error("Can not attach entity when parent entity status is '%s'." % EntityStatus.Status.keys()[parent_entity_info.status])
		return

	var child_entity: Variant = child_entity_info.entity
	var parent_entity: Variant = parent_entity_info.entity
	detach_entity(child_entity.id, user_data)
	child_entity_info.parent_entity = parent_entity
	parent_entity_info.add_child_entity(child_entity)
	parent_entity.on_attached(child_entity, user_data)
	child_entity.on_attach_to(parent_entity, user_data)


func detach_entity(child_entity_id: int, user_data: Variant = null) -> void:
	var child_entity_info := _get_entity_info(child_entity_id)
	if child_entity_info == null:
		push_error("Can not find child entity '%d'." % child_entity_id)
		return

	var parent_entity: Variant = child_entity_info.parent_entity
	if parent_entity == null:
		return

	var parent_entity_info := _get_entity_info(parent_entity.id)
	if parent_entity_info == null:
		push_error("Can not find parent entity '%d'." % parent_entity.id)
		return

	var child_entity: Variant = child_entity_info.entity
	child_entity_info.parent_entity = null
	parent_entity_info.remove_child_entity(child_entity)
	parent_entity.on_detached(child_entity, user_data)
	child_entity.on_detach_from(parent_entity, user_data)


func detach_child_entities(parent_entity_id: int, user_data: Variant = null) -> void:
	var parent_entity_info := _get_entity_info(parent_entity_id)
	if parent_entity_info == null:
		push_error("Can not find parent entity '%d'." % parent_entity_id)
		return

	while parent_entity_info.child_entity_count > 0:
		var child_entity: Variant = parent_entity_info.get_child_entity()
		detach_entity(child_entity.id, user_data)


func _get_entity_info(entity_id: int) -> EntityInfo:
	return _entity_infos.get(entity_id) as EntityInfo


func _internal_show_entity(
	entity_id: int,
	entity_asset_name: String,
	entity_group: EntityGroup,
	entity_instance: Variant,
	is_new_instance: bool,
	duration: float,
	user_data: Variant
) -> void:
	# 组件退树后辅助器可能已被释放，此时按创建失败处理。
	if not is_instance_valid(_entity_helper):
		_show_entity_failure(entity_id, entity_asset_name, entity_group.name, "Entity helper is invalid.", user_data)
		return

	var entity: Variant = _entity_helper.create_entity(entity_instance, entity_group, user_data)
	if entity == null:
		_show_entity_failure(entity_id, entity_asset_name, entity_group.name, "Can not create entity in entity helper.", user_data)
		return

	var entity_info := EntityInfo.create(entity)
	_entity_infos[entity_id] = entity_info
	entity_info.status = EntityStatus.Status.WILL_INIT
	entity.on_init(entity_id, entity_asset_name, entity_group, is_new_instance, user_data)
	entity_info.status = EntityStatus.Status.INITED
	entity_group.add_entity(entity)
	entity_info.status = EntityStatus.Status.WILL_SHOW
	entity.on_show(user_data)
	entity_info.status = EntityStatus.Status.SHOWED

	if not show_entity_success.get_connections().is_empty():
		show_entity_success.emit(ShowEntitySuccessEventArgs.new(entity, duration, user_data))


func _internal_hide_entity(entity_info: EntityInfo, user_data: Variant) -> void:
	while entity_info.child_entity_count > 0:
		var child_entity: Variant = entity_info.get_child_entity()
		hide_entity(child_entity.id, user_data)

	if entity_info.status == EntityStatus.Status.HIDDEN:
		return

	var entity: Variant = entity_info.entity
	detach_entity(entity.id, user_data)
	entity_info.status = EntityStatus.Status.WILL_HIDE
	entity.on_hide(_is_shutdown, user_data)
	entity_info.status = EntityStatus.Status.HIDDEN

	var entity_group := entity.entity_group as EntityGroup
	if entity_group == null:
		push_error("Entity group is invalid.")
		return

	entity_group.remove_entity(entity)
	if not _entity_infos.erase(entity.id):
		push_error("Entity info is unmanaged.")
		return

	if not hide_entity_complete.get_connections().is_empty():
		hide_entity_complete.emit(HideEntityCompleteEventArgs.new(entity.id, entity.entity_asset_name, entity_group, user_data))

	_recycle_queue.append(entity_info)


func _show_entity_failure(entity_id: int, entity_asset_name: String, entity_group_name: String, error_message: String, user_data: Variant) -> void:
	if show_entity_failure.get_connections().is_empty():
		push_error(error_message)
		return

	show_entity_failure.emit(ShowEntityFailureEventArgs.new(entity_id, entity_asset_name, entity_group_name, error_message, user_data))


func _load_asset_success_callback(entity_asset_name: String, entity_asset: Variant, duration: float, user_data: Variant) -> void:
	var show_entity_info := user_data as ShowEntityInfo
	if show_entity_info == null:
		push_error("Show entity info is invalid.")
		return

	if _entities_to_release_on_load.has(show_entity_info.serial_id):
		_entities_to_release_on_load.erase(show_entity_info.serial_id)
		_show_entity_failure(
			show_entity_info.entity_id,
			entity_asset_name,
			show_entity_info.entity_group.name,
			"Load entity '%s' cancelled by HideEntity." % entity_asset_name,
			show_entity_info.user_data
		)
		if is_instance_valid(_entity_helper):
			_entity_helper.release_entity(entity_asset, null)
		return

	_entities_being_loaded.erase(show_entity_info.entity_id)
	var entity_instance_object: EntityInstanceObject = null
	if is_instance_valid(_entity_helper):
		entity_instance_object = EntityInstanceObject.create(
			entity_asset_name,
			entity_asset,
			_entity_helper.instantiate_entity(entity_asset),
			_entity_helper
		)

	if entity_instance_object == null:
		_show_entity_failure(
			show_entity_info.entity_id,
			entity_asset_name,
			show_entity_info.entity_group.name,
			"Can not instantiate entity '%s'." % entity_asset_name,
			show_entity_info.user_data
		)
		return

	show_entity_info.entity_group.register_entity_instance_object(entity_instance_object, true)
	_internal_show_entity(
		show_entity_info.entity_id,
		entity_asset_name,
		show_entity_info.entity_group,
		entity_instance_object.target,
		true,
		duration,
		show_entity_info.user_data
	)


func _load_asset_failure_callback(entity_asset_name: String, status: LoadResourceStatus.Status, error_message: String, user_data: Variant) -> void:
	var show_entity_info := user_data as ShowEntityInfo
	if show_entity_info == null:
		push_error("Show entity info is invalid.")
		return

	if _entities_to_release_on_load.has(show_entity_info.serial_id):
		_entities_to_release_on_load.erase(show_entity_info.serial_id)
		_show_entity_failure(
			show_entity_info.entity_id,
			entity_asset_name,
			show_entity_info.entity_group.name,
			"Load entity '%s' cancelled by HideEntity (load failed: %s)." % [entity_asset_name, error_message],
			show_entity_info.user_data
		)
		return

	_entities_being_loaded.erase(show_entity_info.entity_id)
	_show_entity_failure(
		show_entity_info.entity_id,
		entity_asset_name,
		show_entity_info.entity_group.name,
		"Load entity failure, asset name '%s', status '%s', error message '%s'." % [
			entity_asset_name,
			LoadResourceStatus.Status.keys()[status],
			error_message
		],
		show_entity_info.user_data
	)


func _load_asset_update_callback(entity_asset_name: String, progress: float, user_data: Variant) -> void:
	var show_entity_info := user_data as ShowEntityInfo
	if show_entity_info == null:
		push_error("Show entity info is invalid.")
		return

	if show_entity_update.get_connections().is_empty():
		return

	show_entity_update.emit(ShowEntityUpdateEventArgs.new(
		show_entity_info.entity_id,
		entity_asset_name,
		show_entity_info.entity_group.name,
		progress,
		show_entity_info.user_data
	))
