class_name DownloadCounter
extends RefCounted
## 下载计数器，用于统计当前下载速度。


class CounterNode:
	extends RefCounted

	var delta_length := 0
	var elapse_seconds := 0.0

	func update(real_elapse_seconds: float) -> void:
		elapse_seconds += real_elapse_seconds

	func add_delta_length(p_delta_length: int) -> void:
		delta_length += p_delta_length


var _nodes: Array[CounterNode] = []
var _update_interval := 1.0
var _record_interval := 10.0
var _current_speed := 0.0
var _accumulator := 0.0
var _time_left := 0.0


func _init(p_update_interval: float, p_record_interval: float) -> void:
	if p_update_interval <= 0.0:
		push_error("Update interval is invalid.")
	if p_record_interval <= 0.0:
		push_error("Record interval is invalid.")

	_update_interval = p_update_interval
	_record_interval = p_record_interval
	_reset()


var update_interval: float:
	get:
		return _update_interval
	set(value):
		if value <= 0.0:
			push_error("Update interval is invalid.")
			return

		_update_interval = value
		_reset()


var record_interval: float:
	get:
		return _record_interval
	set(value):
		if value <= 0.0:
			push_error("Record interval is invalid.")
			return

		_record_interval = value
		_reset()


var current_speed: float:
	get:
		return _current_speed


func shutdown() -> void:
	_reset()


func update(_elapse_seconds: float, real_elapse_seconds: float) -> void:
	if _nodes.is_empty():
		return

	_accumulator += real_elapse_seconds
	if _accumulator > _record_interval:
		_accumulator = _record_interval

	_time_left -= real_elapse_seconds

	for node in _nodes:
		node.update(real_elapse_seconds)

	while not _nodes.is_empty() and _nodes[0].elapse_seconds >= _record_interval:
		_nodes.remove_at(0)

	if _nodes.is_empty():
		_reset()
		return

	if _time_left <= 0.0:
		var total_delta_length := 0
		for node in _nodes:
			total_delta_length += node.delta_length

		_current_speed = total_delta_length / _accumulator if _accumulator > 0.0 else 0.0
		_time_left += _update_interval


func record_delta_length(delta_length: int) -> void:
	if delta_length <= 0:
		return

	if not _nodes.is_empty() and _nodes[_nodes.size() - 1].elapse_seconds < _update_interval:
		_nodes[_nodes.size() - 1].add_delta_length(delta_length)
		return

	var node := CounterNode.new()
	node.add_delta_length(delta_length)
	_nodes.append(node)


func _reset() -> void:
	_nodes.clear()
	_current_speed = 0.0
	_accumulator = 0.0
	_time_left = 0.0
