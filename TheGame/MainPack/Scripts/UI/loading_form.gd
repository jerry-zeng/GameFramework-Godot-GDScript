class_name LoadingForm
extends UIFormBase
## 加载界面，显示加载进度并提供显式关闭入口。

@export var m_State: Label
@export var m_HSlider: HSlider

## 当前打开的 LoadingForm 实例（全局仅一个），供加载发起方在完成后显式关闭。
static var current: LoadingForm

var _progress_tween: Tween
var _close_tween: Tween
## 关闭防重入标记，场景加载成功与后续界面打开成功可能先后触发多次。
var _is_close_requested: bool = false


func on_init(p_serial_id: int, p_ui_form_asset_name: String, p_ui_group: UIGroup, p_pause_covered_ui_form: bool, is_new_instance: bool, user_data: Variant) -> void:
	super.on_init(p_serial_id, p_ui_form_asset_name, p_ui_group, p_pause_covered_ui_form, is_new_instance, user_data)
	_is_close_requested = false


func on_recycle() -> void:
	super.on_recycle()

	_is_close_requested = false
	_kill_tweens()


func on_open(user_data: Variant) -> void:
	super.on_open(user_data)

	current = self
	GF.event().subscribe(OpenUIFormUpdateEventArgs.ID, _on_loading_update)
	GF.event().subscribe(LoadSceneUpdateEventArgs.ID, _on_loading_update)


func on_close(is_shutdown: bool, user_data: Variant) -> void:
	if current == self:
		current = null

	super.on_close(is_shutdown, user_data)

	GF.event().unsubscribe(OpenUIFormUpdateEventArgs.ID, _on_loading_update)
	GF.event().unsubscribe(LoadSceneUpdateEventArgs.ID, _on_loading_update)

	# 终止所有 Tween，避免旧实例的延迟关闭回调在实例复用后误关新实例
	_kill_tweens()


func set_log_state(log_state: String, progress: float) -> void:
	if m_HSlider == null:
		return

	m_HSlider.value = 0
	var clamped := clampf(progress, 0.0, 100.0)

	# 平滑过渡，避免进度条跳跃显得生硬
	if _progress_tween != null:
		_progress_tween.kill()
	_progress_tween = create_tween()
	_progress_tween.tween_property(m_HSlider, "value", clamped, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	if m_State != null:
		m_State.text = "%s %.0f%%" % [log_state, clamped]


## 显式关闭加载界面（由加载发起方在加载结束后调用）。
## 先展示「加载完成」再延迟约 0.1 秒关闭，避免关闭瞬间闪烁。
func close_loading() -> void:
	if _is_close_requested:
		return

	_is_close_requested = true
	set_log_state("加载完成", 100)

	# 延迟关闭：tween 绑定在节点上，并校验序列编号与当前实例，
	# 避免旧实例的延迟回调误关复用后的新实例或已关闭的实例。
	var close_serial_id := serial_id
	if _close_tween != null:
		_close_tween.kill()
	_close_tween = create_tween()
	_close_tween.set_ignore_time_scale(true)
	_close_tween.tween_interval(0.1)
	_close_tween.tween_callback(_on_close_timeout.bind(close_serial_id))


func _on_close_timeout(close_serial_id: int) -> void:
	if serial_id != close_serial_id or current != self:
		return

	GF.ui().close_ui_form(self)


func _on_loading_update(_sender: Variant, e: GameEventArgs) -> void:
	var progress := 0.0
	if e is OpenUIFormUpdateEventArgs:
		progress = (e as OpenUIFormUpdateEventArgs).progress
	elif e is LoadSceneUpdateEventArgs:
		progress = (e as LoadSceneUpdateEventArgs).progress

	set_log_state("加载中...", progress * 100.0)


func _kill_tweens() -> void:
	if _progress_tween != null:
		_progress_tween.kill()
		_progress_tween = null

	if _close_tween != null:
		_close_tween.kill()
		_close_tween = null
