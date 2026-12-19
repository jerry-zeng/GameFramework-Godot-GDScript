class_name EventManager
extends GameFrameworkModule
## 事件管理器。

var _event_pool: EventPool


func _init() -> void:
	priority = 7
	_event_pool = EventPool.new(EventPool.Mode.ALLOW_NO_HANDLER | EventPool.Mode.ALLOW_MULTI_HANDLER)


var event_handler_count: int:
	get:
		return _event_pool.handler_count


var event_count: int:
	get:
		return _event_pool.event_count


func count(id: int) -> int:
	return _event_pool.count(id)


func check(id: int, handler: Callable) -> bool:
	return _event_pool.check(id, handler)


func subscribe(id: int, handler: Callable) -> void:
	_event_pool.subscribe(id, handler)


func unsubscribe(id: int, handler: Callable) -> void:
	_event_pool.unsubscribe(id, handler)


func set_default_handler(handler: Callable) -> void:
	_event_pool.set_default_handler(handler)


func fire(sender: Variant, e: GameEventArgs) -> void:
	_event_pool.fire(sender, e)


func fire_now(sender: Variant, e: GameEventArgs) -> void:
	_event_pool.fire_now(sender, e)


func update(elapse_seconds: float, real_elapse_seconds: float) -> void:
	_event_pool.update(elapse_seconds, real_elapse_seconds)


func shutdown() -> void:
	_event_pool.shutdown()
