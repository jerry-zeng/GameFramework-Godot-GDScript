class_name OpenUIFormSuccessEventArgs
extends GameEventArgs
## 打开界面成功事件参数。

const ID := GameEventId.OPEN_UI_FORM_SUCCESS

var ui_form: Variant
var duration: float
var user_data: Variant


func _init(p_ui_form: Variant, p_duration: float, p_user_data: Variant) -> void:
	ui_form = p_ui_form
	duration = p_duration
	user_data = p_user_data


func get_id() -> int:
	return ID
