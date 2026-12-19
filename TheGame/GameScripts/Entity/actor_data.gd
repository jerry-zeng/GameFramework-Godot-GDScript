class_name ActorData
extends RefCounted
## 角色战斗数据。

var hp: int = 0
var max_hp: int = 0


func to_dict() -> Dictionary:
	return {"Hp": hp, "MaxHp": max_hp}


static func from_dict(data: Dictionary) -> ActorData:
	var actor := ActorData.new()
	actor.hp = int(data.get("Hp", 0))
	actor.max_hp = int(data.get("MaxHp", 0))
	return actor
