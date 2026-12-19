class_name EntityComponent
extends GameFrameworkComponent
## 实体组件。

const DEFAULT_PRIORITY := 0

## 每个显示请求的等待器，按实体编号登记，结果写在字段上供 await 之后读取。
class EntityAwaiter:
	extends RefCounted

	signal completed

	var entity: Variant = null
	var error_message: String = ""
	## 回调可能在发起显示的同一调用栈内完成，await 之前就已结束，此时不能再等待信号。
	var finished := false


@export var entity_helper: Script = DefaultEntityHelper
@export var entity_group_helper: Script = DefaultEntityGroupHelper
@export var enable_show_entity_success_event := true
@export var enable_show_entity_failure_event := true
@export var enable_show_entity_update_event := false
@export var enable_hide_entity_complete_event := true
@export var instance_auto_release_interval := 60.0
@export var instance_capacity := 16
@export var instance_priority := 0
@export var entity_group_res: EntityGroupRes

var _entity_manager: EntityManager
var _event_component: EventComponent
var _loading_tasks: Dictionary = {}


func on_init() -> void:
	super.on_init()
	_entity_manager = GameFrameworkEntry.get_module(EntityManager) as EntityManager
	if _entity_manager == null:
		GFLog.fatal("Entity manager is invalid.")
		return

	_event_component = GameEntry.get_component(EventComponent) as EventComponent
	if _event_component == null:
		GFLog.fatal("Event component is invalid.")
		return

	if enable_show_entity_success_event:
		_entity_manager.show_entity_success.connect(_on_show_entity_success)
	_entity_manager.show_entity_failure.connect(_on_show_entity_failure)
	if enable_show_entity_update_event:
		_entity_manager.show_entity_update.connect(_on_show_entity_update)
	if enable_hide_entity_complete_event:
		_entity_manager.hide_entity_complete.connect(_on_hide_entity_complete)

	_entity_manager.set_resource_manager(GameFrameworkEntry.get_module(ResourceManager) as ResourceManager)
	_entity_manager.set_object_pool_manager(GameFrameworkEntry.get_module(ObjectPoolManager) as ObjectPoolManager)

	var helper := entity_helper.new() as EntityHelperBase
	if helper == null:
		GFLog.fatal("Can not create entity helper.")
		return

	helper.name = GFScript.get_class_name(entity_helper)
	add_child(helper)
	_entity_manager.set_entity_helper(helper)


func on_exit_tree() -> void:
	# 关闭时补全所有挂起的显示请求，避免 await 调用方永久挂起。
	var pending := _loading_tasks.values()
	_loading_tasks.clear()
	for awaiter: EntityAwaiter in pending:
		_complete(awaiter, null, "Entity component is shutting down.")

	if _entity_manager != null:
		if _entity_manager.show_entity_success.is_connected(_on_show_entity_success):
			_entity_manager.show_entity_success.disconnect(_on_show_entity_success)
		if _entity_manager.show_entity_failure.is_connected(_on_show_entity_failure):
			_entity_manager.show_entity_failure.disconnect(_on_show_entity_failure)
		if _entity_manager.show_entity_update.is_connected(_on_show_entity_update):
			_entity_manager.show_entity_update.disconnect(_on_show_entity_update)
		if _entity_manager.hide_entity_complete.is_connected(_on_hide_entity_complete):
			_entity_manager.hide_entity_complete.disconnect(_on_hide_entity_complete)
		_entity_manager = null

	super.on_exit_tree()


var entity_count: int:
	get:
		return _entity_manager.entity_count


var entity_group_count: int:
	get:
		return _entity_manager.entity_group_count


func has_entity_group(entity_group_name: String) -> bool:
	return _entity_manager.has_entity_group(entity_group_name)


func get_entity_group(entity_group_name: String) -> EntityGroup:
	return _entity_manager.get_entity_group(entity_group_name)


func get_all_entity_groups() -> Array:
	return _entity_manager.get_all_entity_groups()


func add_entity_group(
	entity_group_name: String,
	instance_auto_release_interval: float,
	instance_capacity: int,
	instance_expire_time: float,
	instance_priority: int
) -> bool:
	if entity_group_name.is_empty():
		GFLog.error("[EntityComponent] Entity group name is invalid.")
		return false

	if _entity_manager.has_entity_group(entity_group_name):
		return false

	var group_helper := entity_group_helper.new() as EntityGroupHelperBase
	if group_helper == null:
		GFLog.fatal("Failed to create entity group helper.")
		return false

	group_helper.name = "%s-%s" % [GFScript.get_class_name(entity_group_helper), entity_group_name]
	add_child(group_helper)
	return _entity_manager.add_entity_group(
		entity_group_name,
		instance_auto_release_interval,
		instance_capacity,
		instance_expire_time,
		instance_priority,
		group_helper
	)


func show_entity(
	entity_id: int,
	entity_asset_name: String,
	entity_group_name: String,
	priority: int = DEFAULT_PRIORITY,
	user_data: Variant = null
) -> void:
	_entity_manager.show_entity(entity_id, entity_asset_name, entity_group_name, priority, user_data)


## 显示实体并等待结果，失败时返回 null 并记录错误。
func show_entity_async(
	entity_id: int,
	entity_asset_name: String,
	entity_group_name: String,
	priority: int = DEFAULT_PRIORITY,
	user_data: Variant = null
) -> Variant:
	if entity_asset_name.is_empty():
		GFLog.error("[EntityComponent] Entity asset name is invalid.")
		return null

	if entity_group_name.is_empty():
		GFLog.error("[EntityComponent] Entity group name is invalid.")
		return null

	# 先登记再发起显示：复用实例时成功回调会在当前调用栈内同步触发。
	var awaiter := EntityAwaiter.new()
	_loading_tasks[entity_id] = awaiter
	if not _entity_manager.show_entity(entity_id, entity_asset_name, entity_group_name, priority, user_data):
		_loading_tasks.erase(entity_id)
		return null

	if not awaiter.finished:
		await awaiter.completed

	if not awaiter.error_message.is_empty():
		GFLog.error("[EntityComponent] %s" % awaiter.error_message)
		return null

	return awaiter.entity


## 隐藏实体，entity 可以是实体编号，也可以是实体对象。
func hide_entity(entity: Variant, user_data: Variant = null) -> void:
	if entity is int:
		_entity_manager.hide_entity(entity, user_data)
		return

	_entity_manager.hide_entity_instance(entity, user_data)


func hide_all_loaded_entities(user_data: Variant = null) -> void:
	_entity_manager.hide_all_loaded_entities(user_data)


func hide_all_loading_entities() -> void:
	_entity_manager.hide_all_loading_entities()


func has_entity(entity_id: int) -> bool:
	return _entity_manager.has_entity(entity_id)


func has_entity_asset(entity_asset_name: String) -> bool:
	return _entity_manager.has_entity_asset(entity_asset_name)


func get_entity(entity_id: int) -> Variant:
	return _entity_manager.get_entity(entity_id)


func get_entity_by_asset_name(entity_asset_name: String) -> Variant:
	return _entity_manager.get_entity_by_asset_name(entity_asset_name)


func get_entities(entity_asset_name: String) -> Array:
	return _entity_manager.get_entities(entity_asset_name)


func get_all_loaded_entities() -> Array:
	return _entity_manager.get_all_loaded_entities()


func is_valid_entity(entity: Variant) -> bool:
	return _entity_manager.is_valid_entity(entity)


func is_loading_entity(entity_id: int) -> bool:
	return _entity_manager.is_loading_entity(entity_id)


func get_all_loading_entity_ids() -> Array[int]:
	return _entity_manager.get_all_loading_entity_ids()


## 附加子实体，同时把子实体节点移到父实体节点下。
func attach_entity(child_entity_id: int, parent_entity_id: int, user_data: Variant = null) -> void:
	detach_entity(child_entity_id, user_data)
	_entity_manager.attach_entity(child_entity_id, parent_entity_id, user_data)

	var child_node := _entity_manager.get_entity(child_entity_id) as Node
	var parent_node := _entity_manager.get_entity(parent_entity_id) as Node
	if child_node == null or parent_node == null:
		return

	var original_parent := child_node.get_parent()
	if original_parent != null and original_parent != parent_node:
		original_parent.remove_child(child_node)

	if child_node.get_parent() != parent_node:
		parent_node.add_child(child_node)


## 解除子实体，同时把子实体节点移回所属实体组节点下。
func detach_entity(child_entity_id: int, user_data: Variant = null) -> void:
	var child_entity: Variant = _entity_manager.get_entity(child_entity_id)
	_entity_manager.detach_entity(child_entity_id, user_data)

	if not is_instance_valid(child_entity):
		return

	var child_node := child_entity as Node
	if child_node == null:
		return

	var group := child_entity.entity_group as EntityGroup
	if group == null or not is_instance_valid(group.helper):
		return

	var current_parent := child_node.get_parent()
	if current_parent != null and current_parent != group.helper:
		current_parent.remove_child(child_node)
		group.helper.add_child(child_node)


func detach_child_entities(parent_entity_id: int, user_data: Variant = null) -> void:
	_entity_manager.detach_child_entities(parent_entity_id, user_data)


func get_parent_entity(child_entity_id: int) -> Variant:
	return _entity_manager.get_parent_entity(child_entity_id)


func get_child_entity_count(parent_entity_id: int) -> int:
	return _entity_manager.get_child_entity_count(parent_entity_id)


func get_child_entity(parent_entity_id: int) -> Variant:
	return _entity_manager.get_child_entity(parent_entity_id)


func get_child_entities(parent_entity_id: int) -> Array:
	return _entity_manager.get_child_entities(parent_entity_id)


func _complete(awaiter: EntityAwaiter, entity: Variant, error_message: String) -> void:
	if awaiter.finished:
		return

	awaiter.finished = true
	awaiter.entity = entity
	awaiter.error_message = error_message
	awaiter.completed.emit()


func _on_show_entity_success(e: ShowEntitySuccessEventArgs) -> void:
	_event_component.fire(self, e)

	var awaiter := _loading_tasks.get(e.entity.id) as EntityAwaiter
	if awaiter != null:
		_loading_tasks.erase(e.entity.id)
		_complete(awaiter, e.entity, "")


func _on_show_entity_failure(e: ShowEntityFailureEventArgs) -> void:
	GFLog.warning("Show entity failure, asset '%s', group '%s', msg '%s'." % [e.entity_asset_name, e.entity_group_name, e.error_message])

	if enable_show_entity_failure_event:
		_event_component.fire(self, e)

	var awaiter := _loading_tasks.get(e.entity_id) as EntityAwaiter
	if awaiter != null:
		_loading_tasks.erase(e.entity_id)
		_complete(awaiter, null, e.error_message)


func _on_show_entity_update(e: ShowEntityUpdateEventArgs) -> void:
	var logic_info := e.user_data as ShowEntityLogicInfo
	if logic_info != null:
		e.entity_logic_type = logic_info.entity_logic_type
		e.user_data = logic_info.user_data

	_event_component.fire(self, e)


func _on_hide_entity_complete(e: HideEntityCompleteEventArgs) -> void:
	_event_component.fire(self, e)
