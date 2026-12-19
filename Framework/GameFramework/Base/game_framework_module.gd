class_name GameFrameworkModule
extends RefCounted
## 游戏框架模块抽象基类。

## 优先级较高的模块会优先轮询，并且关闭操作会后进行。
var priority: int = 0


func update(_elapse_seconds: float, _real_elapse_seconds: float) -> void:
	pass


func shutdown() -> void:
	pass
