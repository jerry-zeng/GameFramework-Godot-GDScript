class_name ScrollableDebuggerWindowBase
extends DebuggerWindowBase
## 可滚动调试器窗口基类。内容写入 DebuggerDraw 上下文，由调试器组件渲染到滚动内容区。

const MB_SIZE := 1024 * 1024
const GB_SIZE := 1024 * 1024 * 1024

## 调试器组件（经 register_debugger_window 注入的首个初始化参数）。
var component: DebuggerComponent

## 绘制上下文。
var draw: DebuggerDraw:
	get:
		return component.draw if component != null else null


func initialize(args: Array = []) -> void:
	if not args.is_empty():
		component = args[0] as DebuggerComponent

	if component == null:
		component = GameEntry.get_component(DebuggerComponent) as DebuggerComponent


func on_draw() -> void:
	if draw == null:
		return

	on_draw_scrollable_window()


## 绘制窗口内容（写入 draw 上下文）。
func on_draw_scrollable_window() -> void:
	pass


## 字节数格式化为可读字符串。
static func get_byte_length_string(byte_length: int) -> String:
	if byte_length < 1024:
		return "%d B" % byte_length

	if byte_length < MB_SIZE:
		return "%.2f KB" % (byte_length / 1024.0)

	if byte_length < GB_SIZE:
		return "%.2f MB" % (byte_length / float(MB_SIZE))

	return "%.2f GB" % (byte_length / float(GB_SIZE))
