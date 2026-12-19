class_name MainForm
extends UIFormBase
## 主界面：显示分数、倒计时、关卡与血量。

@export var m_ScoreLabel: Label
@export var m_TimerLabel: Label
@export var m_LevelLabel: Label
@export var m_SettingButton: Button
@export var m_HpLabel: Label
@export var m_HpHSlider: HSlider

var _interal: float = 0.0
var _timer: float = 0.0


var _cat: CatEntity:
	get:
		return LevelManager.get_instance().cat


func on_init(p_serial_id: int, p_ui_form_asset_name: String, p_ui_group: UIGroup, p_pause_covered_ui_form: bool, is_new_instance: bool, user_data: Variant) -> void:
	super.on_init(p_serial_id, p_ui_form_asset_name, p_ui_group, p_pause_covered_ui_form, is_new_instance, user_data)

	var level_manager := LevelManager.get_instance()
	m_LevelLabel.text = "%s-%d" % [level_manager.level, level_manager.wave_index + 1]
	SoundExtension.play_bgm(GF.sound(), ResourcesCollectionConstant.Music_Fight)

	if is_new_instance:
		m_SettingButton.pressed.connect(_on_setting_button_pressed)
		_cat.hp_changed.connect(_on_cat_hp_changed)

	m_HpHSlider.max_value = _cat.actor_data.max_hp
	m_HpHSlider.value = _cat.actor_data.hp
	m_HpLabel.text = _hp_text()


func on_open(user_data: Variant) -> void:
	super.on_open(user_data)

	m_ScoreLabel.text = _score_text()
	GF.event().subscribe(ScoreChangedEventArgs.ID, _on_score_changed)


func on_close(is_shutdown: bool, user_data: Variant) -> void:
	super.on_close(is_shutdown, user_data)
	GF.event().unsubscribe(ScoreChangedEventArgs.ID, _on_score_changed)


func on_update(elapse_seconds: float, _real_elapse_seconds: float) -> void:
	var level_manager := LevelManager.get_instance()

	_interal += elapse_seconds
	if _interal >= 1.0 and level_manager.timer > _timer:
		_interal = 0.0
		_timer += 1.0
		var time := level_manager.timer - _timer
		m_TimerLabel.text = "%s%d" % [GF.localization().get_string("MainForm.Timer"), int(time)]

	if _timer >= level_manager.timer:
		level_manager.next_wave()
		m_LevelLabel.text = "%s-%d" % [level_manager.level, level_manager.wave_index + 1]
		_timer = 0.0


func _on_cat_hp_changed(hp: int) -> void:
	m_HpHSlider.value = hp
	m_HpLabel.text = _hp_text()


func _on_setting_button_pressed() -> void:
	UIExtension.open_ui_form_by_id(GF.ui(), UIFormId.SETTING_FORM, self)


func _on_score_changed(_sender: Variant, _e: GameEventArgs) -> void:
	m_ScoreLabel.text = _score_text()


func _hp_text() -> String:
	return "%s%d/%d" % [
		GF.localization().get_string("MainForm.Hp"),
		_cat.actor_data.hp,
		_cat.actor_data.max_hp,
	]


func _score_text() -> String:
	var data := GF.archive().current_data as GameData
	var score := data.score if data != null else 0
	return "%s%d" % [GF.localization().get_string("MainForm.Score"), score]
