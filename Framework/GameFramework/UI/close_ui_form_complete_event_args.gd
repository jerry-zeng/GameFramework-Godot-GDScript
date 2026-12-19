class_name CloseUIFormCompleteEventArgs
extends GameEventArgs
## 关闭界面完成事件参数。

const ID := GameEventId.CLOSE_UI_FORM_COMPLETE

var serial_id: int
var ui_form_asset_name: String
var ui_group: UIGroup
var user_data: Variant


func _init(p_serial_id: int, p_ui_form_asset_name: String, p_ui_group: UIGroup, p_user_data: Variant) -> void:
	serial_id = p_serial_id
	ui_form_asset_name = p_ui_form_asset_name
	ui_group = p_ui_group
	user_data = p_user_data


func get_id() -> int:
	return ID
