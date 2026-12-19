class_name UIFormInfo
extends RefCounted
## 界面组内的界面信息，记录暂停与遮挡状态。

var ui_form: Variant
var paused := true
var covered := true


static func create(p_ui_form: Variant) -> UIFormInfo:
	var ui_form_info := UIFormInfo.new()
	ui_form_info.ui_form = p_ui_form
	return ui_form_info
