class_name SliceTestDebuggerWindow
extends DebuggerWindowBase
## 切片验证用的调试器窗口。

var component: DebuggerComponent
var initialize_count := 0
var shutdown_count := 0
var enter_count := 0
var leave_count := 0
var update_count := 0
var draw_count := 0
var click_count := 0


func initialize(args: Array = []) -> void:
	initialize_count += 1
	if not args.is_empty():
		component = args[0] as DebuggerComponent


func shutdown() -> void:
	shutdown_count += 1


func on_enter() -> void:
	enter_count += 1


func on_leave() -> void:
	leave_count += 1


func on_update(_elapse_seconds: float, _real_elapse_seconds: float) -> void:
	update_count += 1


func on_draw() -> void:
	draw_count += 1
	if component == null:
		return

	var draw := component.draw
	draw.title("Slice Test Window")
	draw.button("Click", func() -> void: click_count += 1)
	draw.new_line()
