class_name EntityInfo
extends RefCounted
## 实体信息，记录实体自身状态与父子关系。

var entity: Variant
var status: EntityStatus.Status = EntityStatus.Status.UNKNOWN
var parent_entity: Variant

var _child_entities: Array = []


var child_entity_count: int:
	get:
		return _child_entities.size()


static func create(p_entity: Variant) -> EntityInfo:
	if p_entity == null:
		push_error("Entity is invalid.")
		return null

	var entity_info := EntityInfo.new()
	entity_info.entity = p_entity
	entity_info.status = EntityStatus.Status.WILL_INIT
	return entity_info


func get_child_entity() -> Variant:
	return _child_entities[0] if not _child_entities.is_empty() else null


func get_child_entities() -> Array:
	return _child_entities.duplicate()


func add_child_entity(child_entity: Variant) -> void:
	if _child_entities.has(child_entity):
		push_error("Can not add child entity which is already exist.")
		return

	_child_entities.append(child_entity)


func remove_child_entity(child_entity: Variant) -> void:
	if not _child_entities.has(child_entity):
		push_error("Can not remove child entity which is not exist.")
		return

	_child_entities.erase(child_entity)
