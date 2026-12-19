class_name LogNode
extends RefCounted
## 日志记录结点。

var log_time := ""
var log_frame_count := 0
var log_level: GFLog.Level = GFLog.Level.DEBUG
var log_message := ""
var stack_track := ""


## 创建日志记录结点。
static func create(log_level: GFLog.Level, log_message: String, stack_track: String) -> LogNode:
	var log_node := LogNode.new()
	var time_dict: Dictionary = Time.get_time_dict_from_system()
	var hour: int = time_dict["hour"]
	var minute: int = time_dict["minute"]
	var second: int = time_dict["second"]
	var millisecond := Time.get_ticks_usec() / 1000 % 1000
	log_node.log_time = "%02d:%02d:%02d.%03d" % [hour, minute, second, millisecond]
	log_node.log_frame_count = Engine.get_process_frames()
	log_node.log_level = log_level
	log_node.log_message = log_message
	log_node.stack_track = stack_track
	return log_node


func clear() -> void:
	log_time = ""
	log_frame_count = 0
	log_level = GFLog.Level.DEBUG
	log_message = ""
	stack_track = ""
