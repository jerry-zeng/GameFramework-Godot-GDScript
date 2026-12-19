class_name ShowEntityUpdateEventArgs
extends GameEventArgs
## 显示实体更新事件参数。

const ID := GameEventId.SHOW_ENTITY_UPDATE

var entity_id: int
var entity_asset_name: String
var entity_group_name: String
var progress: float
## 用户数据为 ShowEntityLogicInfo 时，由组件拆出实体逻辑类型后填入。
var entity_logic_type: Variant
var user_data: Variant


func _init(
	p_entity_id: int,
	p_entity_asset_name: String,
	p_entity_group_name: String,
	p_progress: float,
	p_user_data: Variant
) -> void:
	entity_id = p_entity_id
	entity_asset_name = p_entity_asset_name
	entity_group_name = p_entity_group_name
	progress = p_progress
	user_data = p_user_data


func get_id() -> int:
	return ID
