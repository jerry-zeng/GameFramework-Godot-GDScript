class_name GameOver
extends UIFormBase
## 游戏结束界面。

@export var m_Overlay: ColorRect
@export var m_Title: Label
@export var m_BackToMenu: Button


func on_init(p_serial_id: int, p_ui_form_asset_name: String, p_ui_group: UIGroup, p_pause_covered_ui_form: bool, is_new_instance: bool, user_data: Variant) -> void:
	super.on_init(p_serial_id, p_ui_form_asset_name, p_ui_group, p_pause_covered_ui_form, is_new_instance, user_data)

	if is_new_instance:
		m_BackToMenu.pressed.connect(_on_back_to_menu_pressed)


func _on_back_to_menu_pressed() -> void:
	GF.ui().close_ui_form(self)
	LevelManager.get_instance().exit_game()
