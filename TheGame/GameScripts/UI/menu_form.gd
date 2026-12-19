class_name MenuForm
extends UIFormBase
## 主菜单界面。

@export var m_Title: Label
@export var m_Subtitle: Label
@export var m_Rules: Label
@export var m_StartButton: Button
@export var m_SettingButton: Button


func on_init(p_serial_id: int, p_ui_form_asset_name: String, p_ui_group: UIGroup, p_pause_covered_ui_form: bool, is_new_instance: bool, user_data: Variant) -> void:
	super.on_init(p_serial_id, p_ui_form_asset_name, p_ui_group, p_pause_covered_ui_form, is_new_instance, user_data)

	if is_new_instance:
		m_SettingButton.pressed.connect(_on_setting_button_pressed)
		m_StartButton.pressed.connect(_on_start_button_pressed)


func on_open(user_data: Variant) -> void:
	super.on_open(user_data)
	SoundExtension.play_bgm(GF.sound(), ResourcesCollectionConstant.Music_Menu)


func _on_start_button_pressed() -> void:
	GF.ui().close_ui_form(self)
	await LevelManager.get_instance().start_level("1-1")


func _on_setting_button_pressed() -> void:
	UIExtension.open_ui_form_by_id(GF.ui(), UIFormId.SETTING_FORM)
