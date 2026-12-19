class_name DebuggerComponent
extends GameFrameworkComponent
## 调试器组件。由本组件渲染到 RichTextLabel，并把链接点击路由回窗口回调。

## 调试器激活窗口类型。
enum ActiveWindowType {
	## 总是打开。
	ALWAYS_OPEN,
	## 仅在开发（调试）构建中打开。
	ONLY_OPEN_WHEN_DEVELOPMENT,
	## 仅在编辑器中运行时打开。
	ONLY_OPEN_IN_EDITOR,
	## 总是关闭。
	ALWAYS_CLOSE,
}

const DEFAULT_ICON_POSITION := Vector2(10.0, 10.0)
const DEFAULT_WINDOW_POSITION := Vector2(10.0, 10.0)
const DEFAULT_WINDOW_SIZE := Vector2(760.0, 520.0)
const DEFAULT_WINDOW_SCALE := 1.0

const SETTING_ICON_X := "Debugger.Icon.X"
const SETTING_ICON_Y := "Debugger.Icon.Y"
const SETTING_WINDOW_X := "Debugger.Window.X"
const SETTING_WINDOW_Y := "Debugger.Window.Y"
const SETTING_WINDOW_SCALE := "Debugger.Window.Scale"
const FULL_WINDOW_REFRESH_INTERVAL := 0.1

@export var active_window_type: ActiveWindowType = ActiveWindowType.ONLY_OPEN_IN_EDITOR
## 启动时是否直接展开全窗口（否则先显示 FPS 图标）。
@export var show_full_window_on_start := false

var _debugger_manager: DebuggerManager
var _draw := DebuggerDraw.new()
var _fps_counter: FpsCounter
var _console_window: ConsoleWindow

# ---- UI ----
var _canvas_layer: CanvasLayer
var _icon_panel: PanelContainer
var _icon_label: Label
var _window_panel: PanelContainer
var _toolbar_root: VBoxContainer
var _content_label: RichTextLabel

var _show_full_window_state := false
var _full_window_refresh_timer := FULL_WINDOW_REFRESH_INTERVAL
var _toolbar_signature: Variant = null
var _last_content_text: Variant = null
var _window_scale := DEFAULT_WINDOW_SCALE

# ---- 拖拽状态 ----
var _drag_target: Control
var _drag_offset := Vector2.ZERO
var _drag_accum := 0.0


## 调试器绘制上下文（供自定义调试器窗口使用）。
var draw: DebuggerDraw:
	get:
		return _draw


## 当前帧率。
var current_fps: float:
	get:
		return _fps_counter.current_fps if _fps_counter != null else 0.0


## 控制台调试器窗口。
var console_window: ConsoleWindow:
	get:
		return _console_window


## 调试器窗口是否激活（图标或全窗口是否可见）。
var active_window: bool:
	get:
		return _debugger_manager != null and _debugger_manager.active_window
	set(value):
		if _debugger_manager != null:
			_debugger_manager.active_window = value

		if _canvas_layer != null:
			_canvas_layer.visible = value


## 是否显示完整调试器窗口（false 时显示 FPS 图标）。
var show_full_window: bool:
	get:
		return _show_full_window_state
	set(value):
		if _show_full_window_state != value:
			# 切换时驱动选中窗口链的 on_enter / on_leave
			var root: DebuggerWindowGroup = _debugger_manager.debugger_window_root if _debugger_manager != null else null
			if root != null and root.debugger_window_count > 0:
				if value:
					root.on_enter()
				else:
					root.on_leave()

			_show_full_window_state = value
			_toolbar_signature = null
			_last_content_text = null

		_refresh_visibility()


## 调试器窗口缩放。
var window_scale: float:
	get:
		return _window_scale
	set(value):
		_window_scale = clampf(value, 0.5, 4.0)
		if _window_panel != null:
			_window_panel.scale = Vector2.ONE * _window_scale

		if _icon_panel != null:
			_icon_panel.scale = Vector2.ONE * _window_scale


## FPS 图标位置。
var icon_position: Vector2:
	get:
		return _icon_panel.position if _icon_panel != null else DEFAULT_ICON_POSITION
	set(value):
		if _icon_panel != null:
			_icon_panel.position = value


## 调试器窗口位置。
var window_position: Vector2:
	get:
		return _window_panel.position if _window_panel != null else DEFAULT_WINDOW_POSITION
	set(value):
		if _window_panel != null:
			_window_panel.position = value


func on_init() -> void:
	super.on_init()
	_debugger_manager = GameFrameworkEntry.get_module(DebuggerManager) as DebuggerManager
	if _debugger_manager == null:
		GFLog.fatal("Debugger manager is invalid.")
		return

	_fps_counter = FpsCounter.new(0.5)


func on_enter() -> void:
	super.on_enter()
	if _debugger_manager == null:
		return

	_build_ui()
	_register_default_debugger_windows()
	_load_layout_settings()

	match active_window_type:
		ActiveWindowType.ALWAYS_OPEN:
			active_window = true
		ActiveWindowType.ONLY_OPEN_WHEN_DEVELOPMENT:
			active_window = OS.is_debug_build()
		ActiveWindowType.ONLY_OPEN_IN_EDITOR:
			active_window = OS.has_feature("editor")
		_:
			active_window = false

	show_full_window = show_full_window_on_start


func on_update(delta: float) -> void:
	if _debugger_manager == null or _canvas_layer == null:
		return

	_fps_counter.update(delta, delta)

	if not active_window:
		return

	if _show_full_window_state:
		# 全窗口内容每帧重绘 BBCode 开销较大；限频到 10Hz，FPS 计数仍逐帧更新。
		_full_window_refresh_timer += delta
		if _full_window_refresh_timer < FULL_WINDOW_REFRESH_INTERVAL:
			return

		_full_window_refresh_timer = 0.0
		_refresh_toolbar()
		_refresh_content()
	else:
		_refresh_icon()


func on_exit_tree() -> void:
	if _console_window != null:
		_console_window.shutdown()

	super.on_exit_tree()


## 注册调试器窗口。
## 注意：组件会把自身作为首个初始化参数注入（args[0]），自定义窗口可借此访问绘制上下文。
func register_debugger_window(path: String, debugger_window: DebuggerWindowBase, args: Array = []) -> void:
	var merged: Array = [self]
	merged.append_array(args)
	_debugger_manager.register_debugger_window(path, debugger_window, merged)
	_toolbar_signature = null


func unregister_debugger_window(path: String) -> bool:
	var result := _debugger_manager.unregister_debugger_window(path)
	_toolbar_signature = null
	return result


func get_debugger_window(path: String) -> DebuggerWindowBase:
	return _debugger_manager.get_debugger_window(path)


func select_debugger_window(path: String) -> bool:
	var result := _debugger_manager.select_debugger_window(path)
	_toolbar_signature = null
	_last_content_text = null
	return result



## 重置图标 / 窗口布局并保存。
func reset_layout() -> void:
	icon_position = DEFAULT_ICON_POSITION
	window_position = DEFAULT_WINDOW_POSITION
	window_scale = DEFAULT_WINDOW_SCALE
	save_layout_settings()


## 保存图标 / 窗口布局到设置组件。
func save_layout_settings() -> void:
	var setting := GF.setting()
	if setting == null:
		return

	setting.set_float(SETTING_ICON_X, icon_position.x)
	setting.set_float(SETTING_ICON_Y, icon_position.y)
	setting.set_float(SETTING_WINDOW_X, window_position.x)
	setting.set_float(SETTING_WINDOW_Y, window_position.y)
	setting.set_float(SETTING_WINDOW_SCALE, _window_scale)
	setting.save_settings()


func _load_layout_settings() -> void:
	var setting := GF.setting()
	if setting == null:
		return

	icon_position = Vector2(
		setting.get_float(SETTING_ICON_X, DEFAULT_ICON_POSITION.x),
		setting.get_float(SETTING_ICON_Y, DEFAULT_ICON_POSITION.y)
	)
	window_position = Vector2(
		setting.get_float(SETTING_WINDOW_X, DEFAULT_WINDOW_POSITION.x),
		setting.get_float(SETTING_WINDOW_Y, DEFAULT_WINDOW_POSITION.y)
	)
	window_scale = setting.get_float(SETTING_WINDOW_SCALE, DEFAULT_WINDOW_SCALE)



func _register_default_debugger_windows() -> void:
	_console_window = ConsoleWindow.new()
	register_debugger_window("Console", _console_window)

	register_debugger_window("Information/System", SystemInformationWindow.new())
	register_debugger_window("Information/Environment", EnvironmentInformationWindow.new())
	register_debugger_window("Information/Screen", ScreenInformationWindow.new())
	register_debugger_window("Information/Graphics", GraphicsInformationWindow.new())
	register_debugger_window("Information/Input", InputInformationWindow.new())
	register_debugger_window("Information/Path", PathInformationWindow.new())
	register_debugger_window("Information/Scene", SceneInformationWindow.new())
	register_debugger_window("Information/Time", TimeInformationWindow.new())

	register_debugger_window("Profiler/Summary", ProfilerInformationWindow.new())
	register_debugger_window("Profiler/Object Pool", ObjectPoolInformationWindow.new())
	register_debugger_window("Profiler/Resource", ResourceInformationWindow.new())
	register_debugger_window("Profiler/WebRequest", WebRequestInformationWindow.new())
	register_debugger_window("Profiler/Download", DownloadInformationWindow.new())

	register_debugger_window("Other/Settings", SettingsWindow.new())
	register_debugger_window("Other/Operations", OperationsWindow.new())



func _build_ui() -> void:
	_canvas_layer = CanvasLayer.new()
	_canvas_layer.name = "DebuggerCanvas"
	_canvas_layer.layer = 100
	_canvas_layer.visible = false
	add_child(_canvas_layer)

	_build_icon()
	_build_window()
	_refresh_visibility()


func _build_icon() -> void:
	_icon_panel = PanelContainer.new()
	_icon_panel.name = "DebuggerIcon"
	_icon_panel.position = DEFAULT_ICON_POSITION
	_icon_panel.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.07, 0.1, 0.85), Color(0.3, 0.5, 0.7, 0.9)))

	_icon_label = Label.new()
	_icon_label.text = "FPS: --"
	_icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_icon_label.custom_minimum_size = Vector2(96.0, 36.0)
	_icon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_panel.add_child(_icon_label)

	_icon_panel.gui_input.connect(_on_icon_gui_input)
	_canvas_layer.add_child(_icon_panel)


func _build_window() -> void:
	_window_panel = PanelContainer.new()
	_window_panel.name = "DebuggerWindow"
	_window_panel.position = DEFAULT_WINDOW_POSITION
	_window_panel.custom_minimum_size = DEFAULT_WINDOW_SIZE
	_window_panel.add_theme_stylebox_override("panel", _make_style(Color(0.04, 0.05, 0.08, 0.94), Color(0.35, 0.55, 0.75, 1.0)))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	_window_panel.add_child(vbox)

	# ---- 标题栏（拖拽区）----
	var title_bar := PanelContainer.new()
	title_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	title_bar.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.13, 0.2, 1.0), Color(0.0, 0.0, 0.0, 0.0)))
	title_bar.gui_input.connect(_on_title_bar_gui_input)

	var title_row := HBoxContainer.new()
	title_bar.add_child(title_row)

	var title_label := Label.new()
	title_label.text = "GODOT GAME FRAMEWORK DEBUGGER"
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	title_row.add_child(title_label)

	var close_button := Button.new()
	close_button.text = "  ×  "
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.flat = true
	close_button.pressed.connect(func() -> void: show_full_window = false)
	title_row.add_child(close_button)
	vbox.add_child(title_bar)

	# ---- 页签区 ----
	_toolbar_root = VBoxContainer.new()
	_toolbar_root.add_theme_constant_override("separation", 2)
	vbox.add_child(_toolbar_root)

	# ---- 内容区 ----
	_content_label = RichTextLabel.new()
	_content_label.bbcode_enabled = true
	_content_label.scroll_active = true
	_content_label.selection_enabled = true
	_content_label.context_menu_enabled = true
	_content_label.fit_content = false
	_content_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_label.add_theme_font_size_override("normal_font_size", 14)
	_content_label.add_theme_font_size_override("bold_font_size", 14)
	_content_label.add_theme_font_size_override("mono_font_size", 14)
	_content_label.meta_clicked.connect(_on_meta_clicked)
	vbox.add_child(_content_label)

	_canvas_layer.add_child(_window_panel)


static func _make_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	style.set_border_width_all(1)
	style.set_content_margin_all(6.0)
	return style



func _refresh_visibility() -> void:
	if _icon_panel != null:
		_icon_panel.visible = not _show_full_window_state

	if _window_panel != null:
		_window_panel.visible = _show_full_window_state


func _refresh_icon() -> void:
	if _console_window == null:
		return

	var counts := _console_window.get_log_counts()
	var warning_count: int = counts["warning"]
	var error_count: int = counts["error"]
	var fatal_count: int = counts["fatal"]
	var color := Color.WHITE
	if error_count + fatal_count > 0:
		color = Color.RED
	elif warning_count > 0:
		color = Color.YELLOW

	_icon_label.add_theme_color_override("font_color", color)
	_icon_label.text = "FPS: %.2f" % _fps_counter.current_fps


func _refresh_toolbar() -> void:
	# 以名称 + 选中索引作为签名，仅在结构 / 选中变化时重建按钮
	var signature := ""
	var group: DebuggerWindowGroup = _debugger_manager.debugger_window_root
	while group != null:
		signature += "|".join(group.get_debugger_window_names())
		signature += "#%d;" % group.selected_index
		group = group.selected_window as DebuggerWindowGroup

	if signature == _toolbar_signature:
		return

	_toolbar_signature = signature
	_rebuild_toolbar()


func _rebuild_toolbar() -> void:
	for child in _toolbar_root.get_children():
		_toolbar_root.remove_child(child)
		child.queue_free()

	var group: DebuggerWindowGroup = _debugger_manager.debugger_window_root
	var is_root := true
	while group != null:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)

		var names := group.get_debugger_window_names()
		for i in names.size():
			var button := Button.new()
			button.text = names[i]
			button.toggle_mode = true
			button.button_pressed = i == group.selected_index
			button.focus_mode = Control.FOCUS_NONE
			button.add_theme_font_size_override("font_size", 14)

			var captured_group := group
			var captured_index := i
			button.pressed.connect(func() -> void: _on_toolbar_button_pressed(captured_group, captured_index))
			row.add_child(button)

		if is_root:
			var spacer := Control.new()
			spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(spacer)

			var close_button := Button.new()
			close_button.text = "Close"
			close_button.focus_mode = Control.FOCUS_NONE
			close_button.modulate = Color(1.0, 0.65, 0.65)
			close_button.add_theme_font_size_override("font_size", 14)
			close_button.pressed.connect(func() -> void: show_full_window = false)
			row.add_child(close_button)
			is_root = false

		_toolbar_root.add_child(row)
		group = group.selected_window as DebuggerWindowGroup


func _on_toolbar_button_pressed(group: DebuggerWindowGroup, index: int) -> void:
	if group.selected_index != index:
		var previous_window := group.selected_window
		if previous_window != null:
			previous_window.on_leave()

		group.selected_index = index
		var current_window := group.selected_window
		if current_window != null:
			current_window.on_enter()

		_last_content_text = null

	# 无论是否切换都强制重建，修正 ToggleMode 按钮的按下态
	_toolbar_signature = null


func _refresh_content() -> void:
	var leaf_window: DebuggerWindowBase = _debugger_manager.debugger_window_root
	while leaf_window is DebuggerWindowGroup:
		leaf_window = (leaf_window as DebuggerWindowGroup).selected_window

	_draw.clear()
	if leaf_window != null:
		leaf_window.on_draw()

	var text := _draw.get_text()
	if text != _last_content_text:
		_last_content_text = text
		_content_label.text = text

	_content_label.scroll_following = _draw.scroll_following


func _on_meta_clicked(meta: Variant) -> void:
	_draw.handle_meta(str(meta))
	_last_content_text = null



func _on_icon_gui_input(event: InputEvent) -> void:
	_on_drag_input(event, _icon_panel, true)


func _on_title_bar_gui_input(event: InputEvent) -> void:
	_on_drag_input(event, _window_panel, false)


func _on_drag_input(event: InputEvent, target: Control, is_icon: bool) -> void:
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index != MOUSE_BUTTON_LEFT:
			return

		if mouse_button.pressed:
			_drag_target = target
			_drag_offset = target.get_global_mouse_position() - target.global_position
			_drag_accum = 0.0
		else:
			if _drag_target == target:
				if _drag_accum <= 6.0 and is_icon:
					# 视为点击：展开全窗口
					show_full_window = true
				elif _drag_accum > 6.0:
					save_layout_settings()

			_drag_target = null
	elif event is InputEventMouseMotion and _drag_target == target:
		var mouse_motion := event as InputEventMouseMotion
		_drag_accum += mouse_motion.relative.length()
		var position := target.get_global_mouse_position() - _drag_offset

		# 钳制在视口内
		var viewport_size := target.get_viewport_rect().size
		var target_size := target.size * target.scale
		position.x = clampf(position.x, 0.0, maxf(0.0, viewport_size.x - target_size.x))
		position.y = clampf(position.y, 0.0, maxf(0.0, viewport_size.y - target_size.y))
		target.position = position


