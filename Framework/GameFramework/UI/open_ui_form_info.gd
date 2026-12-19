class_name OpenUIFormInfo
extends RefCounted
## 打开界面请求信息，作为加载资源时的用户数据传递。

var serial_id: int
var ui_group: UIGroup
var pause_covered_ui_form: bool
var user_data: Variant


static func create(p_serial_id: int, p_ui_group: UIGroup, p_pause_covered_ui_form: bool, p_user_data: Variant) -> OpenUIFormInfo:
	var open_ui_form_info := OpenUIFormInfo.new()
	open_ui_form_info.serial_id = p_serial_id
	open_ui_form_info.ui_group = p_ui_group
	open_ui_form_info.pause_covered_ui_form = p_pause_covered_ui_form
	open_ui_form_info.user_data = p_user_data
	return open_ui_form_info
