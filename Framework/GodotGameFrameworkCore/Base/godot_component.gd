class_name GodotComponent
extends Node
## Godot 组件基类，把引擎生命周期回调包装成 on_* 虚方法，供子类按统一风格重写。


func _enter_tree() -> void:
	on_init()


func _ready() -> void:
	on_enter()


func _process(delta: float) -> void:
	on_update(delta)


func _physics_process(delta: float) -> void:
	on_fixed_update(delta)


func _exit_tree() -> void:
	on_exit_tree()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		on_pre_destroy()


func on_init() -> void:
	pass


func on_enter() -> void:
	pass


func on_update(_delta: float) -> void:
	pass


func on_fixed_update(_delta: float) -> void:
	pass


func on_exit_tree() -> void:
	pass


func on_pre_destroy() -> void:
	pass
