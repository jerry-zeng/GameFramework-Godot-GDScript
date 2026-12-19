class_name EventPool
extends RefCounted
## 事件池。

enum Mode {
	ALLOW_NO_HANDLER = 1,
	ALLOW_MULTI_HANDLER = 2,
	ALLOW_DUPLICATE_HANDLER = 4,
}

var _handlers: Dictionary = {}
var _events: Array = []
var _mode: int
var _default_handler := Callable()


var handler_count: int:
	get:
		var total := 0
		for handlers: Array in _handlers.values():
			total += handlers.size()
		return total


var event_count: int:
	get:
		return _events.size()


func _init(mode: int = 0) -> void:
	_mode = mode


func update(_elapse_seconds: float, _real_elapse_seconds: float) -> void:
	while not _events.is_empty():
		var event: Array = _events.pop_front()
		_handle_event(event[0], event[1])


func shutdown() -> void:
	clear()
	_handlers.clear()
	_default_handler = Callable()


func clear() -> void:
	_events.clear()


func count(id: int) -> int:
	return _handlers[id].size() if _handlers.has(id) else 0


func check(id: int, handler: Callable) -> bool:
	return _handlers.has(id) and _handlers[id].has(handler)


func subscribe(id: int, handler: Callable) -> void:
	if not handler.is_valid():
		push_error("Event handler is invalid.")
		return

	if not _handlers.has(id):
		_handlers[id] = [handler]
	elif (_mode & Mode.ALLOW_MULTI_HANDLER) == 0:
		push_error("Event '%d' not allow multi handler." % id)
	elif (_mode & Mode.ALLOW_DUPLICATE_HANDLER) == 0 and check(id, handler):
		push_error("Event '%d' not allow duplicate handler." % id)
	else:
		_handlers[id].append(handler)


func unsubscribe(id: int, handler: Callable) -> void:
	if not handler.is_valid():
		push_error("Event handler is invalid.")
		return

	if not _handlers.has(id) or not _handlers[id].has(handler):
		push_error("Event '%d' not exists specified handler." % id)
		return

	_handlers[id].erase(handler)
	if _handlers[id].is_empty():
		_handlers.erase(id)


func set_default_handler(handler: Callable) -> void:
	_default_handler = handler


## 抛出事件，事件会在抛出后的下一帧分发。
func fire(sender: Variant, e: GameEventArgs) -> void:
	if e == null:
		push_error("Event is invalid.")
		return
	_events.append([sender, e])


## 抛出事件立即模式，事件会立刻分发。
func fire_now(sender: Variant, e: GameEventArgs) -> void:
	if e == null:
		push_error("Event is invalid.")
		return
	_handle_event(sender, e)


func _handle_event(sender: Variant, e: GameEventArgs) -> void:
	var id := e.get_id()
	if _handlers.has(id):
		# 先快照再逐个确认：分发期间退订的处理函数不应再被调用。
		var snapshot: Array = _handlers[id].duplicate()
		for handler: Callable in snapshot:
			if handler.is_valid() and _handlers.has(id) and _handlers[id].has(handler):
				handler.call(sender, e)
	elif _default_handler.is_valid():
		_default_handler.call(sender, e)
	elif (_mode & Mode.ALLOW_NO_HANDLER) == 0:
		push_error("Event '%d' not allow no handler." % id)
