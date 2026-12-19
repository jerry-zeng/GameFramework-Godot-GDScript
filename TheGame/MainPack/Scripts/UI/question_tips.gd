class_name QuestionTips
extends UIFormBase
## 询问提示界面，提供「取消」与「确认」两个按钮及回调。

@export var m_Label: Label
@export var m_Btn_Cancle: Button
@export var m_Btn_Confirm: Button

var _cancel: Callable
var _confirm: Callable


func on_init(p_serial_id: int, p_ui_form_asset_name: String, p_ui_group: UIGroup, p_pause_covered_ui_form: bool, is_new_instance: bool, user_data: Variant) -> void:
	super.on_init(p_serial_id, p_ui_form_asset_name, p_ui_group, p_pause_covered_ui_form, is_new_instance, user_data)

	if is_new_instance:
		m_Btn_Cancle.pressed.connect(_on_cancel_pressed)
		m_Btn_Confirm.pressed.connect(_on_confirm_pressed)


func set_action(content: String, cancel_txt: String, confirm_txt: String, cancel: Callable = Callable(), confirm: Callable = Callable()) -> void:
	m_Label.text = content
	_cancel = cancel
	_confirm = confirm
	m_Btn_Cancle.text = cancel_txt
	m_Btn_Confirm.text = confirm_txt


func on_recycle() -> void:
	super.on_recycle()
	_cancel = Callable()
	_confirm = Callable()


func _on_cancel_pressed() -> void:
	GF.ui().close_ui_form(self)
	if _cancel.is_valid():
		_cancel.call()


func _on_confirm_pressed() -> void:
	GF.ui().close_ui_form(self)
	if _confirm.is_valid():
		_confirm.call()
