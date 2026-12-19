class_name PingEventArgs
extends GameEventArgs
## 切片验证用的测试事件参数。

const ID := GameEventId.PING

var payload: String = ""


func get_id() -> int:
	return ID
