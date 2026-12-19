class_name HideEntityCompleteEventArgs
extends GameEventArgs
## 隐藏实体完成事件参数。

const ID := GameEventId.HIDE_ENTITY_COMPLETE

var entity_id: int
var entity_asset_name: String
var entity_group: EntityGroup
var user_data: Variant


func _init(p_entity_id: int, p_entity_asset_name: String, p_entity_group: EntityGroup, p_user_data: Variant) -> void:
	entity_id = p_entity_id
	entity_asset_name = p_entity_asset_name
	entity_group = p_entity_group
	user_data = p_user_data


func get_id() -> int:
	return ID
