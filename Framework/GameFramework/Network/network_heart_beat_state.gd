class_name NetworkHeartBeatState
extends RefCounted
## 心跳状态。

var heart_beat_elapse_seconds: float = 0.0
var miss_heart_beat_count: int = 0


func reset(reset_heart_beat_elapse_seconds: bool) -> void:
	if reset_heart_beat_elapse_seconds:
		heart_beat_elapse_seconds = 0.0

	miss_heart_beat_count = 0
