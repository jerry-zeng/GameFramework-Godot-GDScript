class_name DebuggerDraw
extends RefCounted
## 调试器绘制上下文。
## 以 BBCode 文本模拟 IMGUI 风格的调试器绘制：窗口把内容写入本类，调试器组件渲染到 RichTextLabel，
## 并把 [url] 链接点击路由回本帧注册的回调，实现按钮 / 开关等交互。

const BUTTON_COLOR := "#7EC8FF"
const TOGGLE_ON_COLOR := "#7EFF9E"
const TOGGLE_OFF_COLOR := "#9AA5B1"
const ITEM_NAME_COLOR := "#8FBCE6"
const TITLE_COLOR := "#FFD37E"
const SEPARATOR_COLOR := "#3A4A5A"

## 是否请求内容区自动滚动到底部（锁定滚动，控制台用）。
var scroll_following := false

var _text := ""
var _actions: Dictionary = {}
var _action_id := 0


## 清空本帧绘制内容与交互回调，由调试器组件每帧绘制前调用。
func clear() -> void:
	_text = ""
	_actions.clear()
	_action_id = 0
	scroll_following = false


## 转义 BBCode 特殊字符，避免内容中的 '[' 被解析为标签（日志内容尤其需要）。
static func esc(text: String) -> String:
	return "" if text.is_empty() else text.replace("[", "[lb]")


## 追加原始 BBCode 文本（不转义）。
func append_raw(bbcode: String) -> void:
	_text += bbcode


## 绘制一行普通文本（自动转义 + 换行）。
func label(text: String) -> void:
	_text += esc(text) + "\n"


## 绘制小节标题。
func title(text: String) -> void:
	_text += "[b][color=%s]%s[/color][/b]\n" % [TITLE_COLOR, esc(text)]


## 绘制一条水平分隔线。
func separator() -> void:
	_text += "[color=%s]────────────────────────────────────────────────[/color]\n" % SEPARATOR_COLOR


## 空行。
func space() -> void:
	_text += "\n"


## 换行（结束当前内联按钮 / 开关行）。
func new_line() -> void:
	_text += "\n"


## 开始两列信息表格。
func begin_table() -> void:
	_text += "[table=2]"


## 结束两列信息表格。
func end_table() -> void:
	_text += "[/table]\n"


## 两列信息条目（须在 begin_table / end_table 之间调用）。
func draw_item(item_name: String, value: String) -> void:
	_text += "[cell][color=%s]%s[/color]      [/cell][cell]%s[/cell]" % [
		ITEM_NAME_COLOR,
		esc(item_name),
		esc(value)
	]


## 内联按钮，点击触发回调。
func button(button_label: String, on_click: Callable) -> void:
	var id := _register_action(on_click)
	_text += "[url=%s][color=%s][lb] %s [rb][/color][/url]  " % [id, BUTTON_COLOR, esc(button_label)]


## 内联开关，点击取反并回调新值。
func toggle(value: bool, toggle_label: String, on_changed: Callable) -> void:
	var id := _register_action(func() -> void:
		if on_changed.is_valid():
			on_changed.call(not value)
	)
	_text += "[url=%s][color=%s]%s%s[/color][/url]  " % [
		id,
		TOGGLE_ON_COLOR if value else TOGGLE_OFF_COLOR,
		"[lb]x[rb] " if value else "[lb]  [rb] ",
		esc(toggle_label)
	]


## 可点击文本（内容为原始 BBCode，调用方自行转义），如控制台日志行。
func link(bbcode_inner: String, on_click: Callable) -> void:
	var id := _register_action(on_click)
	_text += "[url=%s]%s[/url]" % [id, bbcode_inner]


## 获取本帧绘制的 BBCode 文本。
func get_text() -> String:
	return _text


## 路由 meta_clicked 链接点击到对应回调。
func handle_meta(id: String) -> bool:
	if not _actions.has(id):
		return false

	var action: Callable = _actions[id]
	if action.is_valid():
		action.call()
	return true


func _register_action(action: Callable) -> String:
	var id := "a%d" % _action_id
	_action_id += 1
	_actions[id] = action
	return id
