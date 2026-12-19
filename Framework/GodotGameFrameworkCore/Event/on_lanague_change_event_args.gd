class_name OnLanagueChangeEventArgs
extends GameEventArgs
## 语言切换事件参数。

const ID := GameEventId.LANGUAGE_CHANGED

var language: Language.Value = Language.Value.ENGLISH


static func create(p_language: Language.Value) -> OnLanagueChangeEventArgs:
	var e := OnLanagueChangeEventArgs.new()
	e.language = p_language
	return e


func get_id() -> int:
	return ID
