class_name EntityExtension
extends RefCounted
## 实体组件扩展方法。
##
## C# 版是 EntityComponent 的扩展方法，GDScript 没有扩展方法，
## 因此改为静态方法并显式传入组件。

static var _next_entity_id := 0


## 按实体编号显示实体，返回实体编号，配置缺失时返回 -1。
static func show_entity_by_id(entity_component: EntityComponent, entity_id: int, user_data: Variant = null) -> int:
	var config := _find_entity_config(entity_id)
	if config == null:
		return -1

	var serial_id := _next_id()
	entity_component.show_entity(serial_id, config.asset_path, config.entity_group_name, EntityComponent.DEFAULT_PRIORITY, user_data)
	return serial_id


## 按资源路径显示实体，返回实体编号。
static func show_entity_by_asset(entity_component: EntityComponent, asset_path: String, entity_group_name: String, user_data: Variant = null) -> int:
	var serial_id := _next_id()
	entity_component.show_entity(serial_id, asset_path, entity_group_name, EntityComponent.DEFAULT_PRIORITY, user_data)
	return serial_id


## 按实体编号异步显示实体，失败时返回 null。
static func show_entity_async_by_id(entity_component: EntityComponent, entity_id: int, user_data: Variant = null) -> Variant:
	var config := _find_entity_config(entity_id)
	if config == null:
		return null

	var serial_id := _next_id()
	return await entity_component.show_entity_async(serial_id, config.asset_path, config.entity_group_name, EntityComponent.DEFAULT_PRIORITY, user_data)


## 安全隐藏实体，entity 可以是实体编号，也可以是实体对象。
## 实体不存在、仍在加载或引用已失效时不做处理。
static func hide_entity_safe(entity_component: EntityComponent, entity: Variant, user_data: Variant = null) -> void:
	if entity is int:
		if entity_component.has_entity(entity) and not entity_component.is_loading_entity(entity):
			entity_component.hide_entity(entity, user_data)
		return

	if entity != null and entity_component.is_valid_entity(entity):
		entity_component.hide_entity(entity, user_data)


static func _next_id() -> int:
	_next_entity_id += 1
	return _next_entity_id


static func _find_entity_config(entity_id: int) -> EntityConfig:
	var table := ConfigSystem.get_tables().tb_entity_config
	if table == null:
		Log.error("EntityConfig data table is not available.")
		return null

	for config: EntityConfig in table.data_list:
		if config.entity_id == entity_id:
			return config

	Log.error("Entity %s not found in EntityConfig" % entity_id)
	return null
