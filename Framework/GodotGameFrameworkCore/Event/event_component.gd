class_name EventComponent
extends GameFrameworkComponent
## 事件组件。

var _event_manager: EventManager


var event_handler_count: int:
	get:
		return _event_manager.event_handler_count


var event_count: int:
	get:
		return _event_manager.event_count


func on_init() -> void:
	super.on_init()
	_event_manager = GameFrameworkEntry.get_module(EventManager) as EventManager
	if _event_manager == null:
		GFLog.fatal("Event manager is invalid.")


func count(id: int) -> int:
	return _event_manager.count(id)


func check(id: int, handler: Callable) -> bool:
	return _event_manager.check(id, handler)


func subscribe(id: int, handler: Callable) -> void:
	_event_manager.subscribe(id, handler)


func unsubscribe(id: int, handler: Callable) -> void:
	_event_manager.unsubscribe(id, handler)


func set_default_handler(handler: Callable) -> void:
	_event_manager.set_default_handler(handler)


## 触发事件，事件会在触发后的下一帧分发。
func fire(sender: Variant, e: GameEventArgs) -> void:
	_event_manager.fire(sender, e)


## 触发事件立即模式，事件会立刻分发。
func fire_now(sender: Variant, e: GameEventArgs) -> void:
	_event_manager.fire_now(sender, e)
