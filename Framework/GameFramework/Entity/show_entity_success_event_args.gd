class_name ShowEntitySuccessEventArgs
extends GameEventArgs
## 显示实体成功事件参数。

const ID := GameEventId.SHOW_ENTITY_SUCCESS

var entity: Variant
var duration: float
var user_data: Variant


func _init(p_entity: Variant, p_duration: float, p_user_data: Variant) -> void:
	entity = p_entity
	duration = p_duration
	user_data = p_user_data


func get_id() -> int:
	return ID
