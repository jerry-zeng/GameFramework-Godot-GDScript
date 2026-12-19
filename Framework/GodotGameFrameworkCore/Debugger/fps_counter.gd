class_name FpsCounter
extends RefCounted
## 帧率计数器。

var _update_interval := 0.5
var _current_fps := 0.0
var _frames := 0
var _accumulator := 0.0
var _time_left := 0.0


func _init(update_interval: float = 0.5) -> void:
	if update_interval <= 0.0:
		update_interval = 0.5

	_update_interval = update_interval
	reset()


## 刷新间隔（秒）。
var update_interval: float:
	get:
		return _update_interval
	set(value):
		if value <= 0.0:
			return

		_update_interval = value
		reset()


var current_fps: float:
	get:
		return _current_fps


func update(_elapse_seconds: float, real_elapse_seconds: float) -> void:
	_frames += 1
	_accumulator += real_elapse_seconds
	_time_left -= real_elapse_seconds

	if _time_left <= 0.0:
		_current_fps = float(_frames) / _accumulator if _accumulator > 0.0 else 0.0
		_frames = 0
		_accumulator = 0.0
		_time_left += _update_interval


func reset() -> void:
	_current_fps = 0.0
	_frames = 0
	_accumulator = 0.0
	_time_left = 0.0
