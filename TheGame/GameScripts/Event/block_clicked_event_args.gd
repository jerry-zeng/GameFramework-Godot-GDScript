class_name BlockClickedEventArgs
extends GameEventArgs
## 方块点击事件参数。

const ID := 10011

var entity_id: int = 0
var block_type_id: int = 0
var score_delta: int = 0


func get_id() -> int:
	return ID


static func create(p_entity_id: int, p_block_type_id: int, p_score_delta: int) -> BlockClickedEventArgs:
	var e := BlockClickedEventArgs.new()
	e.entity_id = p_entity_id
	e.block_type_id = p_block_type_id
	e.score_delta = p_score_delta
	return e
