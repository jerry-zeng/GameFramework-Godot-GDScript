class_name UpdateDriver
extends GameFrameworkComponent
## 更新驱动器，把组件的帧更新转发给单例系统。

var _update_listeners: Array[Callable] = []
var _fixed_update_listeners: Array[Callable] = []


func on_init() -> void:
	super.on_init()
	SingletonSystem.set_update_driver(self)


func on_update(delta: float) -> void:
	super.on_update(delta)
	for listener: Callable in _update_listeners.duplicate():
		if listener.is_valid():
			listener.call(delta)


func on_fixed_update(delta: float) -> void:
	super.on_fixed_update(delta)
	for listener: Callable in _fixed_update_listeners.duplicate():
		if listener.is_valid():
			listener.call(delta)


func add_update_listener(listener: Callable) -> void:
	_update_listeners.append(listener)


func add_fixed_update_listener(listener: Callable) -> void:
	_fixed_update_listeners.append(listener)


func remove_update_listener(listener: Callable) -> void:
	_update_listeners.erase(listener)


func remove_fixed_update_listener(listener: Callable) -> void:
	_fixed_update_listeners.erase(listener)
