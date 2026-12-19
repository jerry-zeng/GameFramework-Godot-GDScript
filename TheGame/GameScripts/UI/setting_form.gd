class_name SettingForm
extends UIFormBase
## 设置界面：语言切换、音乐与音效音量、返回主菜单。

const LANGUAGE_DISPLAY_NAMES := {
	"ChineseSimplified": "简体中文",
	"English": "English",
	"French": "Français",
	"German": "Deutsch",
	"Italian": "Italiano",
	"Japanese": "日本語",
	"Korean": "한국어",
	"Portuguese": "Português",
	"Russian": "Русский",
	"Spanish": "Español",
}

@export var m_MusicHSlider: HSlider
@export var m_EffectHSlider: HSlider
@export var m_CloseButton: Button
@export var m_OptionButton: OptionButton
@export var m_BackToMenuButton: Button


func on_init(p_serial_id: int, p_ui_form_asset_name: String, p_ui_group: UIGroup, p_pause_covered_ui_form: bool, is_new_instance: bool, user_data: Variant) -> void:
	super.on_init(p_serial_id, p_ui_form_asset_name, p_ui_group, p_pause_covered_ui_form, is_new_instance, user_data)

	if not is_new_instance:
		return

	m_CloseButton.pressed.connect(_on_close_button_pressed)

	var file_names := GF.localization().get_localization_file_names()
	for i in file_names.size():
		var file_name := file_names[i]
		m_OptionButton.add_item(LANGUAGE_DISPLAY_NAMES.get(file_name, file_name), i)
	m_OptionButton.item_selected.connect(_on_language_selected)

	m_MusicHSlider.value_changed.connect(_on_music_volume_changed)
	m_EffectHSlider.value_changed.connect(_on_effect_volume_changed)
	m_BackToMenuButton.pressed.connect(_on_back_to_menu)


func on_open(user_data: Variant) -> void:
	super.on_open(user_data)

	GF.base().pause_game()
	m_BackToMenuButton.visible = user_data is MainForm


func on_close(is_shutdown: bool, user_data: Variant) -> void:
	super.on_close(is_shutdown, user_data)
	GF.base().resume_game()


func _on_close_button_pressed() -> void:
	GF.ui().close_ui_form(self)


func _on_language_selected(index: int) -> void:
	var file_names := GF.localization().get_localization_file_names()
	if index < 0 or index >= file_names.size():
		return

	var language := Language.from_language_name(file_names[index])
	GF.localization().language = language if language != Language.Value.UNSPECIFIED else Language.Value.ENGLISH


func _on_music_volume_changed(value: float) -> void:
	SoundExtension.set_volume(GF.sound(), SoundComponent.DEFAULT_MUSIC_GROUP, value / 100.0)


func _on_effect_volume_changed(value: float) -> void:
	SoundExtension.set_volume(GF.sound(), SoundComponent.DEFAULT_SFX_GROUP, value / 100.0)
	SoundExtension.set_volume(GF.sound(), SoundComponent.DEFAULT_UI_GROUP, value / 100.0)


func _on_back_to_menu() -> void:
	var loading: Variant = await UIExtension.open_loading_ui_form_async(GF.ui())

	GF.ui().close_ui_form(self)

	var main_form_serial_id: Variant = GF.data_node().get_data("MainForm")
	if main_form_serial_id != null:
		GF.ui().close_ui_form(int(main_form_serial_id))

	UIExtension.open_ui_form_by_id(GF.ui(), UIFormId.MENU_FORM)
	GF.entity().hide_all_loaded_entities()
	NodePool.release_all()

	var scene: Variant = GF.data_node().get_data("Scene")
	if scene != null:
		GF.scene().unload_scene(str(scene))

	# 清理完成后显式收掉加载遮罩
	if loading != null:
		loading.close_loading()
