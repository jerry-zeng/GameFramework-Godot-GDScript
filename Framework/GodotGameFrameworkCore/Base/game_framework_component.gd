class_name GameFrameworkComponent
extends GodotComponent
## 游戏框架组件抽象基类。


func on_init() -> void:
	GameEntry.register_component(self)
