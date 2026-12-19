class_name OpenUIFormUpdateEventArgs
extends GameEventArgs
## 打开界面进度更新事件参数。

const ID := GameEventId.OPEN_UI_FORM_UPDATE

var serial_id: int
var ui_form_asset_name: String
var ui_group_name: String
var pause_covered_ui_form: bool
var progress: float
var user_data: Variant


func _init(
	p_serial_id: int,
	p_ui_form_asset_name: String,
	p_ui_group_name: String,
	p_pause_covered_ui_form: bool,
	p_progress: float,
	p_user_data: Variant
) -> void:
	serial_id = p_serial_id
	ui_form_asset_name = p_ui_form_asset_name
	ui_group_name = p_ui_group_name
	pause_covered_ui_form = p_pause_covered_ui_form
	progress = p_progress
	user_data = p_user_data


func get_id() -> int:
	return ID
