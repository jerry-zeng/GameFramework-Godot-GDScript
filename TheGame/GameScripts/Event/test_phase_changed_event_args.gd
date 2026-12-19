class_name TestPhaseChangedEventArgs
extends GameEventArgs
## 流程切换事件参数。

const ID := 10001

var from_procedure: String = ""
var to_procedure: String = ""


func get_id() -> int:
	return ID


static func create(p_from_procedure: String, p_to_procedure: String) -> TestPhaseChangedEventArgs:
	var e := TestPhaseChangedEventArgs.new()
	e.from_procedure = p_from_procedure
	e.to_procedure = p_to_procedure
	return e
