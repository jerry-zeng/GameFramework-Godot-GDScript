class_name ShowEntityFailureEventArgs
extends GameEventArgs
## 显示实体失败事件参数。

const ID := GameEventId.SHOW_ENTITY_FAILURE

var entity_id: int
var entity_asset_name: String
var entity_group_name: String
var error_message: String
var user_data: Variant


func _init(
	p_entity_id: int,
	p_entity_asset_name: String,
	p_entity_group_name: String,
	p_error_message: String,
	p_user_data: Variant
) -> void:
	entity_id = p_entity_id
	entity_asset_name = p_entity_asset_name
	entity_group_name = p_entity_group_name
	error_message = p_error_message
	user_data = p_user_data


func get_id() -> int:
	return ID
