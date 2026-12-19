class_name GameData
extends ArchiveData
## 游戏存档数据。

var score: int = 0
var actors: Array[ActorData] = []


func to_dict() -> Dictionary:
	var data := super.to_dict()
	data["Score"] = score
	var list := []
	for actor in actors:
		list.append(actor.to_dict())
	data["Actors"] = list
	return data


func from_dict(data: Dictionary) -> void:
	super.from_dict(data)
	score = int(data.get("Score", 0))
	actors.clear()
	var raw: Variant = data.get("Actors", [])
	if raw is Array:
		for item: Variant in raw:
			if item is Dictionary:
				actors.append(ActorData.from_dict(item))
