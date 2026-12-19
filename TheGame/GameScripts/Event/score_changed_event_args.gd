class_name ScoreChangedEventArgs
extends GameEventArgs
## 分数变化事件参数。

const ID := 10012

var score_delta: int = 0


func get_id() -> int:
	return ID


static func create(p_score_delta: int) -> ScoreChangedEventArgs:
	var e := ScoreChangedEventArgs.new()
	e.score_delta = p_score_delta
	return e
