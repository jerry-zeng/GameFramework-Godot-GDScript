class_name DebuggerWindowBase
extends RefCounted
## 调试器窗口抽象基类。


func initialize(_args: Array = []) -> void:
	pass


func shutdown() -> void:
	pass


func on_enter() -> void:
	pass


func on_leave() -> void:
	pass


func on_update(_elapse_seconds: float, _real_elapse_seconds: float) -> void:
	pass


func on_draw() -> void:
	pass
